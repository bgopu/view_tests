#!/bin/bash

# Configuration
EMAIL="brindha.gopu@intel.com"
TARGET="${1:-adb_cp_dev1}"
TIMESTAMP=$(date '+%Y-%m-%d %H:%M:%S')
mkdir -p logs
TEMPLATE_FILE="report-template.html"

# Parse optional flags after TARGET:
#   --folder|-f <name>   run only folders matching models/<name>*  (e.g. customer → customer, customer_if, customer_ip)
#   --log|-l    <file>   parse an existing log file instead of re-running dbt
#   bare file path       backward-compat shorthand for --log
FOLDER_FILTER=""
LOG_FILE_ARG=""
i=2
while [ $i -le $# ]; do
    arg="${!i}"
    case "$arg" in
        --folder|-f) ((i++)); FOLDER_FILTER="${!i}" ;;
        --log|-l)    ((i++)); LOG_FILE_ARG="${!i}" ;;
        *)           [ -f "$arg" ] && LOG_FILE_ARG="$arg" ;;
    esac
    ((i++))
done

# Build dbt --select args and file suffix from the folder filter
SELECT_ARGS=""
FOLDER_SUFFIX=""
if [ -n "$FOLDER_FILTER" ]; then
    for dir in models/${FOLDER_FILTER}*/; do
        [ -d "$dir" ] && SELECT_ARGS="${SELECT_ARGS:+$SELECT_ARGS }path:${dir%/}"
    done
    if [ -z "$SELECT_ARGS" ]; then
        echo "ERROR: No model folders found matching 'models/${FOLDER_FILTER}*'"
        exit 1
    fi
    FOLDER_SUFFIX="_${FOLDER_FILTER}"
fi

PARSE_ONLY=false
if [ -n "$LOG_FILE_ARG" ] && [ -f "$LOG_FILE_ARG" ]; then
    LOG_FILE="$LOG_FILE_ARG"
    PARSE_ONLY=true
    echo "Using existing log file: $LOG_FILE"
    STATUS=0
else
    LOG_FILE="logs/dbt-test-results-${TARGET}${FOLDER_SUFFIX}-$(date +%Y%m%d-%H%M%S).txt"
    echo "Running dbt tests${FOLDER_FILTER:+ for folder [$FOLDER_FILTER]}..."
    if [ -n "$SELECT_ARGS" ]; then
        dbt test --target $TARGET --select "$SELECT_ARGS" > $LOG_FILE 2>&1
    else
        dbt test --target $TARGET > $LOG_FILE 2>&1
    fi
    STATUS=$?
fi

# Keep only the last 7 log files for this target/folder
ls -1t logs/dbt-test-results-${TARGET}${FOLDER_SUFFIX}-*.txt 2>/dev/null | tail -n +8 | xargs -r rm -f

# Parse basic metrics
TOTAL_TESTS=$(grep -oP 'TOTAL=\K[0-9]+' $LOG_FILE | tail -1)
PASS_COUNT=$(grep -oP 'PASS=\K[0-9]+' $LOG_FILE | tail -1)
ERROR_COUNT=$(grep -oP 'ERROR=\K[0-9]+' $LOG_FILE | tail -1)
WARN_COUNT=$(grep -oP 'WARN=\K[0-9]+' $LOG_FILE | tail -1)
DURATION=$(grep -oP '[0-9.]+s\)' $LOG_FILE | tail -1 | tr -d 's)')

TOTAL_TESTS=${TOTAL_TESTS:-0}
PASS_COUNT=${PASS_COUNT:-0}
ERROR_COUNT=${ERROR_COUNT:-0}
WARN_COUNT=${WARN_COUNT:-0}
DURATION=${DURATION:-0}

if [ $ERROR_COUNT -eq 0 ]; then
    STATUS_CLASS="pass"
    STATUS_CLASS_BADGE="badge-status-pass"
    STATUS_MSG="ALL TESTS PASSED"
else
    STATUS_CLASS="fail"
    STATUS_CLASS_BADGE="badge-status-fail"
    STATUS_MSG="TESTS FAILED"
fi

# Build error details
ERROR_NUM=1
COMPILATION_ERRORS=0
DATABASE_ERRORS=0
DATA_QUALITY_ISSUES=0

COMPILATION_ERRORS=$(grep -c "Compilation Error" $LOG_FILE)
DATABASE_ERRORS=$(grep -c "Database Error" $LOG_FILE)

TMP_ROWS="/tmp/error_rows_$$.html"
TMP_UNSORTED="/tmp/error_rows_unsorted_$$.html"
> "$TMP_ROWS"
> "$TMP_UNSORTED"

# Pre-compute model list sorted longest-first (done once, reused in all loops)
_MODELS_BY_LEN=$(find models -name '*.sql' 2>/dev/null | sed 's|.*/||;s|\.sql||' | awk '{print length, $0}' | sort -rn | awk '{print $2}')

# Track deduplicated error keys: "<view>:<error_type>" — emit only one row per view/type combo
declare -A _SEEN_ERR_KEY

# Pre-pass: identify views whose tests ERROR with TABLE_OR_VIEW_NOT_FOUND so FAIL rows for
# those views can be suppressed (no point listing column/null failures for a missing view).
# Only marks a view if the MISSING object is the view itself (not an upstream source table).
declare -A _VIEW_NOT_FOUND_VIEWS
while IFS= read -r _eline; do
    _tn=$(echo "$_eline" | sed 's/.*ERROR \(.*\) \[.*/\1/' | sed 's/^[[:space:]]*//' | sed 's/[[:space:].]*$//')
    if grep -B2 -A10 "$_tn" "$LOG_FILE" 2>/dev/null | grep -q "TABLE_OR_VIEW_NOT_FOUND"; then
        _ev=""
        for _m in $_MODELS_BY_LEN; do
            if [[ "$_tn" == *"${_m}"* ]]; then _ev="$_m"; break; fi
        done
        if [ -n "$_ev" ]; then
            _missing_view=$(grep -B2 -A10 "$_tn" "$LOG_FILE" 2>/dev/null | grep -oP 'TABLE_OR_VIEW_NOT_FOUND.*`\K[^`]+' | head -1 | awk -F'.' '{print $NF}')
            [[ "$_missing_view" == "$_ev" ]] && _VIEW_NOT_FOUND_VIEWS["$_ev"]=1
        fi
    fi
done < <(grep " ERROR " "$LOG_FILE" | grep -v "Completed with")

# Parse failures - FAIL lines (data quality issues)
while IFS= read -r line; do
    TEST_NAME=$(echo "$line" | sed 's/.*FAIL [0-9]* \(.*\) \[.*/\1/' | sed 's/^[[:space:]]*//' | sed 's/[[:space:].]*$//')
    FAIL_COUNT=$(echo "$line" | grep -oP 'FAIL \K[0-9]+' | head -1)

    VALIDATION_TYPE="unknown validation"
    COLUMN_NAME=""

    VIEW_NAME=""
    if [[ "$TEST_NAME" == *"not_null"* ]]; then
        VALIDATION_TYPE="NULL value check"
        for _model in $_MODELS_BY_LEN; do
            _pfx="not_null_${_model}_"
            if [[ "$TEST_NAME" == ${_pfx}* ]]; then COLUMN_NAME="${TEST_NAME#$_pfx}"; VIEW_NAME="$_model"; break; fi
        done
    elif [[ "$TEST_NAME" == *"unique"* ]]; then
        VALIDATION_TYPE="uniqueness check"
        for _model in $_MODELS_BY_LEN; do
            _pfx="unique_${_model}_"
            if [[ "$TEST_NAME" == ${_pfx}* ]]; then COLUMN_NAME="${TEST_NAME#$_pfx}"; VIEW_NAME="$_model"; break; fi
        done
    elif [[ "$TEST_NAME" == *"relationships"* ]]; then
        VALIDATION_TYPE="referential integrity check"
        COLUMN_NAME=$(echo "$TEST_NAME" | sed 's/relationships_//' | sed 's/_ref_//' | sed 's/_[^_]*$//')
        for _model in $_MODELS_BY_LEN; do
            if [[ "$TEST_NAME" == *"${_model}"* ]]; then VIEW_NAME="$_model"; break; fi
        done
    elif [[ "$TEST_NAME" == *"accepted_values"* ]]; then
        VALIDATION_TYPE="accepted values check"
        for _model in $_MODELS_BY_LEN; do
            _pfx="accepted_values_${_model}_"
            if [[ "$TEST_NAME" == ${_pfx}* ]]; then COLUMN_NAME="${TEST_NAME#$_pfx}"; VIEW_NAME="$_model"; break; fi
        done
    elif [[ "$TEST_NAME" == *"expect_columns_to_exist"* ]]; then
        VALIDATION_TYPE="missing columns check"
        for _model in $_MODELS_BY_LEN; do
            _pfx="expect_columns_to_exist_${_model}"
            if [[ "$TEST_NAME" == ${_pfx}* ]]; then VIEW_NAME="$_model"; break; fi
        done
    elif [[ "$TEST_NAME" == duplicate_check_* ]]; then
        VALIDATION_TYPE="duplicate key check"
        VIEW_NAME="${TEST_NAME#duplicate_check_}"
    elif [[ "$TEST_NAME" == count_check_* ]]; then
        VALIDATION_TYPE="source-to-target count check"
        VIEW_NAME="${TEST_NAME#count_check_}"
    elif [[ "$TEST_NAME" == *"source_count_matches"* ]]; then
        VALIDATION_TYPE="source-to-target count check"
        for _model in $_MODELS_BY_LEN; do
            if [[ "$TEST_NAME" == *"${_model}"* ]]; then VIEW_NAME="$_model"; break; fi
        done
    fi

    # Suppress FAIL rows for views that don't exist — the one View Not Found ERROR row covers it
    if [[ -n "${_VIEW_NOT_FOUND_VIEWS[$VIEW_NAME]+x}" ]]; then
        continue
    fi

    ERROR_TYPE="Data Quality Issue"
    if [[ "$TEST_NAME" == duplicate_check_* ]]; then
        ERROR_MSG="<b>Duplicate records detected</b> — key columns contain non-unique combinations"
    elif [[ "$TEST_NAME" == *"expect_columns_to_exist"* ]]; then
        ERROR_MSG="<b>$FAIL_COUNT column(s) missing</b> from view"
    else
        ERROR_MSG="<b>$FAIL_COUNT record(s)</b> failed <b>$VALIDATION_TYPE</b>"
    fi
    if [ ! -z "$COLUMN_NAME" ]; then
        ERROR_MSG="$ERROR_MSG for column: <code style='background:#e9ecef;padding:2px 5px;border-radius:3px;font-size:11px;font-family:monospace;'>$COLUMN_NAME</code>"
    fi

    # Extract compiled SQL file path from the log for this specific test
    COMPILED_FILE=$(grep -A5 "Failure in test $TEST_NAME" "$LOG_FILE" | grep -oP 'compiled code at \K[^\r\n]+' | head -1 | tr '\\' '/')

    # For count_check failures: run compiled SQL via Databricks to get actual Expected/Got counts
    COUNT_DETAIL=""
    if [[ "$PARSE_ONLY" = "false" && ("$TEST_NAME" == count_check_* || "$TEST_NAME" == *"source_count_matches"*) && -n "$COMPILED_FILE" && -f "$COMPILED_FILE" ]]; then
        COUNT_DETAIL=$(python3 - "$COMPILED_FILE" "$TARGET" <<'PYEOF'
import sys, yaml
compiled_file = sys.argv[1]
target = sys.argv[2]
try:
    with open('profiles.yml') as f:
        profiles = yaml.safe_load(f)
    conn_cfg = profiles['view_tests']['outputs'][target]
    host = conn_cfg['host'].replace('https://','').rstrip('/')
    http_path = conn_cfg['http_path']
    token = conn_cfg['token']
    from databricks import sql as dbsql
    with open(compiled_file) as f:
        query = f.read()
    conn = dbsql.connect(server_hostname=host, http_path=http_path, access_token=token)
    cursor = conn.cursor()
    cursor.execute(query)
    rows = cursor.fetchall()
    if rows:
        cols = [d[0] for d in cursor.description]
        row = dict(zip(cols, rows[0]))
        src = row.get('source_row_count', '?')
        mdl = row.get('model_row_count', '?')
        if isinstance(src, int) and isinstance(mdl, int):
            print(f"Expected: {src:,}, Got: {mdl:,}")
        else:
            print(f"Expected: {src}, Got: {mdl}")
    cursor.close()
    conn.close()
except Exception:
    pass
PYEOF
        )
    fi
    if [ -n "$COUNT_DETAIL" ]; then
        ERROR_MSG="$ERROR_MSG &mdash; <span style='background:#fff3cd;border:1px solid #ffc107;padding:2px 6px;border-radius:3px;font-size:11px;font-family:monospace;font-weight:600;color:#856404;'>$COUNT_DETAIL</span>"
    fi

    SOLUTION="<span style='color:#999;font-style:italic;font-size:11px;'>No compiled SQL found</span>"
    if [ ! -z "$COMPILED_FILE" ] && [ -f "$COMPILED_FILE" ]; then
        # Collapse newlines to <br> so the entire row stays on ONE line in TMP_UNSORTED.
        # This fixes: (1) broken serial numbers, (2) truncated query display.
        FAILED_QUERY_HTML=$(cat "$COMPILED_FILE" 2>/dev/null \
            | sed 's/^[[:space:]]*//' \
            | sed '/^$/d' \
            | sed 's/&/\&amp;/g; s/</\&lt;/g; s/>/\&gt;/g' \
            | sed ':a;N;$!ba;s/\n/<br>/g')
        SOLUTION="<div style='background:#f8f9fa;padding:10px;border-radius:3px;font-size:10px;overflow-x:auto;margin:0;border:1px solid #dee2e6;font-family:monospace;line-height:1.6;'>$FAILED_QUERY_HTML</div>"
    fi

    DISPLAY_TEST_NAME="$TEST_NAME"
    [[ "$TEST_NAME" == *"expect_columns_to_exist"* ]] && DISPLAY_TEST_NAME="Confirm the Column list as per the mapping"
    [[ "$TEST_NAME" == count_check_* || "$TEST_NAME" == *"source_count_matches"* ]] && DISPLAY_TEST_NAME="Count check between source and target"

    # Derive domain from view name to look up assignee
    ROW_DOMAIN=$(find models -name "${VIEW_NAME}.sql" 2>/dev/null | head -1 | awk -F'/' '{print $(NF-1)}')
    case "${ROW_DOMAIN,,}" in
        customer*)  ASSIGNEE="Purna / Kavya" ;;
        supplier*)  ASSIGNEE="Kavya / Purna" ;;
        calendar)   ASSIGNEE="Preethi / Purna" ;;
        location)   ASSIGNEE="Preethi / Purna" ;;
        reference)  ASSIGNEE="Preethi / Purna" ;;
        item)       ASSIGNEE="Yah Ching / Sheow Liang" ;;
        worker)     ASSIGNEE="Hadi" ;;
        finance)    ASSIGNEE="Bharathi / Bee Lee" ;;
        commodity)  ASSIGNEE="Preethi / Purna" ;;
        *)          ASSIGNEE="" ;;
    esac

    printf '%s\x01%s\n' "${VIEW_NAME:-_unknown}" "<tr style='background: __BGCOLOR__;'><td style='padding:10px;border:1px solid #ddd;text-align:center;'><b>__ROWNUM__</b></td><td style='padding:10px;border:1px solid #ddd;word-break:break-word;font-size:11px;font-family:monospace;'>$VIEW_NAME</td><td style='padding:10px;border:1px solid #ddd;word-break:break-word;font-size:11px;'>$DISPLAY_TEST_NAME</td><td style='padding:10px;border:1px solid #ddd;text-align:center;'><span style='background:#ffc107;color:#000;padding:4px 8px;border-radius:4px;font-size:10px;white-space:nowrap;'>$ERROR_TYPE</span></td><td style='padding:10px;border:1px solid #ddd;font-size:11px;font-family:Segoe UI,sans-serif;'>$ERROR_MSG</td><td style='padding:10px;border:1px solid #ddd;font-size:11px;white-space:nowrap;'>$ASSIGNEE</td><td style='padding:10px;border:1px solid #ddd;font-size:11px;'>$SOLUTION</td></tr>" >> "$TMP_UNSORTED"

    ((DATA_QUALITY_ISSUES++))
done < <(grep " FAIL [0-9]* " "$LOG_FILE")

# Parse ERROR lines (compilation/database errors)
while IFS= read -r line; do
    TEST_NAME=$(echo "$line" | sed 's/.*ERROR \(.*\) \[.*/\1/' | sed 's/^[[:space:]]*//' | sed 's/[[:space:].]*$//')

    # Resolve clean model name from TEST_NAME using longest-first matching
    ERR_VIEW_NAME=""
    for _model in $_MODELS_BY_LEN; do
        if [[ "$TEST_NAME" == *"${_model}"* ]]; then ERR_VIEW_NAME="$_model"; break; fi
    done

    ERROR_TYPE="Unknown"
    ERROR_MSG="Check log for details"
    SOLUTION="Review test configuration"

    if grep -B2 -A10 "$TEST_NAME" "$LOG_FILE" | grep -q "dbt_expectations.*is undefined\|dbt_utils.*is undefined"; then
        ERROR_TYPE="Missing Package"
        ERROR_MSG="dbt package not installed (dbt_expectations or dbt_utils)"
        SOLUTION="<code>dbt deps</code>"
    elif grep -B2 -A10 "$TEST_NAME" "$LOG_FILE" | grep -q "TABLE_OR_VIEW_NOT_FOUND"; then
        MISSING_PATH=$(grep -B2 -A10 "$TEST_NAME" "$LOG_FILE" | grep -oP 'TABLE_OR_VIEW_NOT_FOUND.*`\K[^`]+' | head -1)
        MISSING_VIEW=$(echo "$MISSING_PATH" | awk -F'.' '{print $NF}')
        if [[ -n "$ERR_VIEW_NAME" && "$MISSING_VIEW" != "$ERR_VIEW_NAME" ]]; then
            ERROR_TYPE="Upstream Dependency Missing"
            ERROR_MSG="Source table <code style='background:#ffe6e6;padding:2px 4px;'>$MISSING_PATH</code> does not exist — upstream ingestion pipeline not yet active in <b>$TARGET</b>"
            SOLUTION="<span style='color:#6c757d;font-style:italic;'>Contact data engineering team to activate the upstream pipeline in this environment.</span>"
        else
            ERROR_TYPE="View Not Found"
            ERROR_MSG="View <code style='background:#e9ecef;padding:2px 4px;'>$MISSING_VIEW</code> does not exist in database"
            SOLUTION="<code>dbt run --target $TARGET</code>"
        fi
    elif grep -B2 -A10 "$TEST_NAME" "$LOG_FILE" | grep -q "UNRESOLVED_COLUMN"; then
        ERROR_TYPE="Column Not Found"
        WRONG_COL=$(grep -B2 -A10 "$TEST_NAME" "$LOG_FILE" | grep -oP 'UNRESOLVED_COLUMN.*name `\K[^`]+' | head -1)
        SUGGESTIONS=$(grep -B2 -A10 "$TEST_NAME" "$LOG_FILE" | grep -oP 'Did you mean one of the following\? \[\K[^\]]+' | head -1)
        ERROR_MSG="Column <code style='background:#ffe6e6;padding:2px 4px;'>$WRONG_COL</code> not found. Suggestions: <code style='background:#e9ecef;padding:2px 4px;'>$SUGGESTIONS</code>"
        SOLUTION="Update schema.yml with correct column names"
    elif grep -B2 -A10 "$TEST_NAME" "$LOG_FILE" | grep -q "Compilation Error"; then
        ERROR_TYPE="Compilation Error"
        ERROR_MSG="Test syntax or configuration error"
        SOLUTION="Check schema.yml syntax"
    else
        ERROR_TYPE="Database Error"
        ERROR_MSG="Connection or query error - check execution log"
        SOLUTION="<code>dbt debug --target $TARGET</code>"
    fi

    # Derive domain from resolved model name for assignee lookup
    ERR_ROW_DOMAIN=$(find models -name "${ERR_VIEW_NAME}.sql" 2>/dev/null | head -1 | awk -F'/' '{print $(NF-1)}')
    case "${ERR_ROW_DOMAIN,,}" in
        customer*)  ERR_ASSIGNEE="Purna / Kavya" ;;
        supplier*)  ERR_ASSIGNEE="Kavya / Purna" ;;
        calendar)   ERR_ASSIGNEE="Preethi / Purna" ;;
        location)   ERR_ASSIGNEE="Preethi / Purna" ;;
        reference)  ERR_ASSIGNEE="Preethi / Purna" ;;
        item)       ERR_ASSIGNEE="Yah Ching / Sheow Liang" ;;
        worker)     ERR_ASSIGNEE="Hadi" ;;
        finance)    ERR_ASSIGNEE="Bharathi / Bee Lee" ;;
        commodity)  ERR_ASSIGNEE="Preethi / Purna" ;;
        *)          ERR_ASSIGNEE="Purna" ;;
    esac

    DISPLAY_VIEW="${ERR_VIEW_NAME:-$TEST_NAME}"
    if   [[ "$TEST_NAME" == count_check_* ]];             then ERR_TEST_DISPLAY="Source count check"
    elif [[ "$TEST_NAME" == expect_columns_to_exist_* ]]; then ERR_TEST_DISPLAY="Column list check"
    elif [[ "$TEST_NAME" == not_null_* ]];                then ERR_TEST_DISPLAY="Not null check"
    elif [[ "$TEST_NAME" == unique_* ]];                  then ERR_TEST_DISPLAY="Unique check"
    elif [[ "$TEST_NAME" == relationships_* ]];           then ERR_TEST_DISPLAY="Referential integrity"
    elif [[ "$TEST_NAME" == accepted_values_* ]];         then ERR_TEST_DISPLAY="Accepted values check"
    else                                                       ERR_TEST_DISPLAY="Schema / DB error"
    fi

    # Deduplicate: emit only one row per (view, error_type) combination
    _ERR_DEDUP_KEY="${DISPLAY_VIEW}:${ERROR_TYPE}"
    if [[ -n "${_SEEN_ERR_KEY[$_ERR_DEDUP_KEY]+x}" ]]; then
        continue
    fi
    _SEEN_ERR_KEY[$_ERR_DEDUP_KEY]=1

    printf '%s\x01%s\n' "~${ERR_VIEW_NAME:-_error}" "<tr style='background: __BGCOLOR__;'><td style='padding:10px;border:1px solid #ddd;text-align:center;'><b>__ROWNUM__</b></td><td style='padding:10px;border:1px solid #ddd;word-break:break-word;font-size:11px;font-family:monospace;'>$DISPLAY_VIEW</td><td style='padding:10px;border:1px solid #ddd;word-break:break-word;font-size:11px;'>$ERR_TEST_DISPLAY</td><td style='padding:10px;border:1px solid #ddd;text-align:center;'><span style='background:#dc3545;color:white;padding:4px 8px;border-radius:4px;font-size:10px;white-space:nowrap;'>$ERROR_TYPE</span></td><td style='padding:10px;border:1px solid #ddd;font-size:12px;'>$ERROR_MSG</td><td style='padding:10px;border:1px solid #ddd;font-size:11px;white-space:nowrap;'>$ERR_ASSIGNEE</td><td style='padding:10px;border:1px solid #ddd;font-size:11px;'>$SOLUTION</td></tr>" >> "$TMP_UNSORTED"
done < <(grep " ERROR " "$LOG_FILE" | grep -v "Completed with")

# Sort all rows by view name and re-number with alternating row colours
if [ -s "$TMP_UNSORTED" ]; then
    sort -t $'\x01' -k1,1 "$TMP_UNSORTED" | \
        awk -F $'\x01' 'BEGIN{n=1} { bg=(n%2==0)?"#f8f9fa":"white"; row=$2; gsub(/__BGCOLOR__/,bg,row); gsub(/__ROWNUM__/,n,row); print row; n++ }' > "$TMP_ROWS"
fi
rm -f "$TMP_UNSORTED"

# Build ERROR_ROWS from temp file
if [ -s "$TMP_ROWS" ]; then
    ERROR_ROWS=$(cat "$TMP_ROWS")
elif [ $ERROR_COUNT -gt 0 ]; then
    ERROR_ROWS="<tr><td colspan='5' style='text-align:center;padding:20px;color:#856404;'>⚠️ No detailed error information could be parsed. Check the execution log below.</td></tr>"
else
    ERROR_ROWS="<tr><td colspan='5' style='text-align:center;padding:20px;color:#28a745;font-size:14px;'>✅ All tests passed! No errors found.</td></tr>"
fi
rm -f "$TMP_ROWS"

# Get tested views directly from models folder (recursive, domain subfolders)
VIEW_BADGES=""
while IFS= read -r sql_file; do
    view=$(basename "$sql_file" .sql)
    domain=$(basename "$(dirname "$sql_file")")
    [ "$domain" = "models" ] && domain=""
    label="$view"
    [ -n "$domain" ] && label="<span style='color:#888;font-size:10px;'>[$domain]</span> $view"
    VIEW_BADGES+="<li style='padding:3px 0;font-size:13px;color:#333;'>$label</li>"
done < <(
    if [ -n "$FOLDER_FILTER" ]; then
        find models/${FOLDER_FILTER}* -name '*.sql' 2>/dev/null | sort
    else
        find models -name '*.sql' 2>/dev/null | sort
    fi
)
[ -z "$VIEW_BADGES" ] && VIEW_BADGES="<li style='color:#999;'>No views detected</li>"

FOLDER_SCOPE=""
[ -n "$FOLDER_FILTER" ] && FOLDER_SCOPE=" &nbsp;|&nbsp; Scope: ${FOLDER_FILTER}"
REPORT_FILE="report${FOLDER_SUFFIX}.html"
FOOTER_TIMESTAMP=$(date '+%Y-%m-%d %H:%M:%S')

# Use a local work dir so both bash and Windows python3 see the same path
TMPDIR="./tmp_work_$$"
mkdir -p "$TMPDIR"

cp "$TEMPLATE_FILE"   "$TMPDIR/tpl.html"
printf '%s' "$ERROR_ROWS"  > "$TMPDIR/rows.html"
printf '%s' "$VIEW_BADGES" > "$TMPDIR/badges.html"
head -500 "$LOG_FILE" | sed 's/&/\&amp;/g; s/</\&lt;/g; s/>/\&gt;/g' > "$TMPDIR/log.html"

# Convert to Windows path for python3
TMPDIR_WIN=$(cygpath -w "$TMPDIR")

# Generate report.html using python3 - PYTHONUTF8=1 forces UTF-8 stdout on Windows
PYTHONUTF8=1 python3 - "$TMPDIR_WIN" "$TARGET" "$TIMESTAMP" "$STATUS_CLASS" "$STATUS_MSG" \
           "$TOTAL_TESTS" "$PASS_COUNT" "$ERROR_COUNT" "$WARN_COUNT" \
           "$DATA_QUALITY_ISSUES" "$COMPILATION_ERRORS" "$DATABASE_ERRORS" \
           "$DURATION" "$FOOTER_TIMESTAMP" "$STATUS_CLASS_BADGE" "$FOLDER_SCOPE" > "$REPORT_FILE" <<'PYEOF'

import sys, os

tmpdir     = sys.argv[1]
target     = sys.argv[2]
timestamp  = sys.argv[3]
status_cls = sys.argv[4]
status_msg = sys.argv[5]
total      = sys.argv[6]
passed     = sys.argv[7]
errors     = sys.argv[8]
warns      = sys.argv[9]
dqi        = sys.argv[10]
comp_err   = sys.argv[11]
db_err     = sys.argv[12]
duration   = sys.argv[13]
footer_ts  = sys.argv[14]
status_badge  = sys.argv[15] if len(sys.argv) > 15 else 'badge-status-pass'
folder_scope  = sys.argv[16] if len(sys.argv) > 16 else ''

try:
    secs = float(duration)
    if secs >= 3600:
        h = int(secs // 3600)
        m = int((secs % 3600) // 60)
        duration_label = f'{h}h {m}m'
    elif secs >= 60:
        m = int(secs // 60)
        s = int(secs % 60)
        duration_label = f'{m}m {s}s'
    else:
        duration_label = f'{secs:.2f}s'
except ValueError:
    duration_label = f'{duration}s'

with open(os.path.join(tmpdir, 'tpl.html'),    encoding='utf-8') as f: html       = f.read()
with open(os.path.join(tmpdir, 'rows.html'),   encoding='utf-8') as f: error_rows = f.read()
with open(os.path.join(tmpdir, 'log.html'),    encoding='utf-8') as f: log_esc    = f.read()
with open(os.path.join(tmpdir, 'badges.html'), encoding='utf-8') as f: badges     = f.read()

log_esc = log_esc.replace('\n', '<br>')

html = html.replace('{{TARGET}}',             target)
html = html.replace('{{TIMESTAMP}}',          timestamp)
html = html.replace('{{STATUS_CLASS}}',       status_cls)
html = html.replace('{{STATUS_MSG}}',         status_msg)
html = html.replace('{{TOTAL_TESTS}}',        total)
html = html.replace('{{PASS_COUNT}}',         passed)
html = html.replace('{{ERROR_COUNT}}',        errors)
html = html.replace('{{WARN_COUNT}}',         warns)
html = html.replace('{{DATA_QUALITY_ISSUES}}',dqi)
html = html.replace('{{COMPILATION_ERRORS}}', comp_err)
html = html.replace('{{DATABASE_ERRORS}}',    db_err)
html = html.replace('{{DURATION}}',           duration_label)
html = html.replace('{{FOOTER_TIMESTAMP}}',   footer_ts)
html = html.replace('{{STATUS_CLASS_BADGE}}',  status_badge)
html = html.replace('{{FOLDER_SCOPE}}',        folder_scope)
html = html.replace('{{VIEW_BADGES}}',        badges)
html = html.replace('{{ERROR_ROWS}}',         error_rows)
html = html.replace('{{LOG_ESCAPED}}',        log_esc)

sys.stdout.buffer.write(html.encode('utf-8'))
PYEOF

# Cleanup
rm -rf "$TMPDIR"

echo "Report generated: $(pwd)/$REPORT_FILE"
echo "Summary: Total=$TOTAL_TESTS Pass=$PASS_COUNT Error=$ERROR_COUNT Warn=$WARN_COUNT"

# Regenerate the test-coverage issues xlsx — includes live run failures sheet
XLSX_FILE="docs/View_Test_Coverage_Issues.xlsx"
export _DBT_LOG_FILE="$LOG_FILE"
export _DBT_TOTAL="$TOTAL_TESTS"
export _DBT_PASS="$PASS_COUNT"
export _DBT_ERROR="$ERROR_COUNT"
export _DBT_WARN="$WARN_COUNT"
export _DBT_TARGET="$TARGET"
export _DBT_TIMESTAMP="$TIMESTAMP"
python3 - <<'PYEOF'
import openpyxl, os, re
from openpyxl.styles import PatternFill, Font, Alignment, Border, Side
from openpyxl.utils import get_column_letter
from datetime import date

# ── env vars passed from bash ──────────────────────────────────────────────
log_file  = os.environ.get('_DBT_LOG_FILE', '')
total_t   = os.environ.get('_DBT_TOTAL',   '0')
pass_t    = os.environ.get('_DBT_PASS',    '0')
error_t   = os.environ.get('_DBT_ERROR',   '0')
warn_t    = os.environ.get('_DBT_WARN',    '0')
target    = os.environ.get('_DBT_TARGET',  '')
timestamp = os.environ.get('_DBT_TIMESTAMP', '')

# ── shared styles ──────────────────────────────────────────────────────────
hdr_fill   = PatternFill('solid', fgColor='1F4E79')
hdr_font   = Font(bold=True, color='FFFFFF', size=11)
miss_fill  = PatternFill('solid', fgColor='FCE4D6')
ok_fill    = PatternFill('solid', fgColor='E2EFDA')
fail_fill  = PatternFill('solid', fgColor='FCE4D6')
err_fill   = PatternFill('solid', fgColor='F4CCCC')
pass_fill  = PatternFill('solid', fgColor='E2EFDA')
warn_fill  = PatternFill('solid', fgColor='FFF2CC')
thin = Border(
    left=Side(style='thin'), right=Side(style='thin'),
    top=Side(style='thin'),  bottom=Side(style='thin'))
center = Alignment(horizontal='center', vertical='center', wrap_text=True)
left   = Alignment(horizontal='left',   vertical='center', wrap_text=True)

def hdr_row(ws, headers):
    for c, h in enumerate(headers, 1):
        cell = ws.cell(row=1, column=c, value=h)
        cell.fill = hdr_fill; cell.font = hdr_font
        cell.alignment = center; cell.border = thin
    ws.row_dimensions[1].height = 28

# ── helper: derive domain / zone / assignee from folder name ──────────────
def folder_meta(folder):
    domain = folder.replace('_if','').replace('_ip','').replace('_',' ').title().strip()
    zone   = 'IF' if folder.endswith('_if') else ('IP' if folder.endswith('_ip') else 'CP')
    assignee_map = {
        'customer': 'Purna / Kavya', 'supplier': 'Kavya / Purna',
        'calendar': 'Preethi / Purna', 'location': 'Preethi / Purna',
        'common reference': 'Preethi / Purna', 'item': 'Yah Ching / Sheow Liang',
        'finance': 'Bharathi / Bee Lee', 'commodity': 'Preethi / Purna',
    }
    assignee = assignee_map.get(domain.lower(), '')
    return domain, zone, assignee

# ── Sheet 1 : Test Coverage Issues ─────────────────────────────────────────
wb = openpyxl.Workbook()
ws1 = wb.active
ws1.title = 'Test Coverage Issues'
hdr_row(ws1, ['Domain', 'Zone', 'View Name', 'Columns Exist', 'Source Count',
               'Duplicates Check', 'Not Null', 'Status', 'Reason'])

cov_rows = []
for root, dirs, files in os.walk('models'):
    for f in sorted(files):
        if not f.endswith('.yml'):
            continue
        path = os.path.join(root, f)
        content = open(path, encoding='utf-8').read()
        has_col = 'Y' if 'expect_columns_to_exist' in content else 'N'
        has_src = 'Y' if 'source_count_matches'    in content else 'N'
        has_dup = 'Y' if 'no_duplicates'           in content else 'N'
        has_nn  = 'Y' if 'not_null'                in content else 'N'
        folder  = os.path.basename(root)          # platform-safe, no backslash issues
        view    = f.replace('.yml', '')
        domain, zone, _ = folder_meta(folder)
        status  = 'OK' if all(x == 'Y' for x in [has_col, has_src, has_dup, has_nn]) else 'MISSING'
        reason  = '' if status == 'OK' else 'No mapping document available'
        cov_rows.append((domain, zone, view, has_col, has_src, has_dup, has_nn, status, reason))

cov_rows.sort(key=lambda x: (x[7], x[0], x[1], x[2]))
for r, row in enumerate(cov_rows, 2):
    for c, val in enumerate(row, 1):
        cell = ws1.cell(row=r, column=c, value=val)
        cell.border = thin
        cell.alignment = center if c in [2,4,5,6,7,8] else left
        if row[7] == 'MISSING':
            cell.fill = miss_fill
        elif c in [4,5,6,7]:
            cell.fill = ok_fill

for i, w in enumerate([18, 6, 60, 16, 16, 18, 12, 12, 35], 1):
    ws1.column_dimensions[get_column_letter(i)].width = w
ws1.freeze_panes = 'A2'

# ── Sheet 2 : All Test Results (live run) ──────────────────────────────────
ws2 = wb.create_sheet('All Test Results')
hdr_row(ws2, ['#', 'Domain', 'Zone', 'View Name', 'Test Category', 'Result', 'Fail Count', 'Description', 'Assignee', 'Compiled Query'])

# index compiled SQL files: stem -> full path
compiled_index = {}
compiled_dir = os.path.join('target', 'compiled', 'generic_tests')
if os.path.isdir(compiled_dir):
    for _cf in os.listdir(compiled_dir):
        if _cf.endswith('.sql'):
            compiled_index[os.path.splitext(_cf)[0]] = os.path.join(compiled_dir, _cf)

def get_query(tname):
    path = compiled_index.get(tname)
    if path and os.path.isfile(path):
        return open(path, encoding='utf-8', errors='replace').read().strip()
    for stem, path in compiled_index.items():
        if stem.startswith(tname[:40]):
            return open(path, encoding='utf-8', errors='replace').read().strip()
    return '-- compiled SQL not found in target/compiled/generic_tests'

def describe_result(tname, cnt, result, error_detail=''):
    cnt_s = f'{cnt} record(s)' if cnt else ''
    if result == 'PASS':
        if 'expect_columns_to_exist' in tname:      return 'All expected columns are present in the view.'
        if tname.startswith('count_check_') or 'source_count_matches' in tname: return 'Source and target row counts match.'
        if tname.startswith('duplicate_check_') or 'no_duplicates' in tname:    return 'No duplicate key combinations found.'
        if 'not_null' in tname:                     return 'No NULL values found in the checked column.'
        return 'Test passed.'
    # ERROR branch checked first — before test-type descriptions — so upstream/missing errors
    # are never overwritten by the generic FAIL descriptions below.
    if result == 'ERROR':
        if error_detail.startswith('UPSTREAM:'):
            missing = error_detail[9:]
            return (f'Upstream source table `{missing}` does not exist in this environment. '
                    'This is an upstream data pipeline dependency — the ingestion job '
                    'for this source has not run in this environment. '
                    'Contact the data engineering team to activate the pipeline.')
        if error_detail.startswith('VIEW_NOT_FOUND:'):
            missing = error_detail[15:]
            return (f'View `{missing}` does not exist in the database. '
                    'Deploy the view first: dbt run --target <target>.')
        return ('Test could not execute. Possible causes: '
                '(1) View does not exist — run dbt run first. '
                '(2) Compilation error in schema.yml syntax. '
                '(3) Database connection or permission issue.')
    if 'expect_columns_to_exist' in tname:
        return (f'{cnt_s} column(s) missing from view. '
                'One or more expected columns defined in schema.yml are absent. '
                'Verify the view definition matches the mapping document.')
    if tname.startswith('count_check_') or 'source_count_matches' in tname:
        return ('Row count mismatch — source table(s) and target view differ. '
                'Check ETL pipeline, filter conditions, or deduplication logic. '
                'Run compiled query to see Expected vs Got counts.')
    if tname.startswith('duplicate_check_') or 'no_duplicates' in tname:
        return (f'{cnt_s} duplicate key combination(s) detected. '
                'Key columns contain non-unique values. '
                'Review source deduplication or grain definition.')
    if 'not_null' in tname:
        col = re.sub(r'^not_null_.+?_([a-z][a-z0-9_]+)$', r'\1', tname)
        return (f'{cnt_s} NULL value(s) found in column \'{col}\'. '
                'This column is expected to always have a value. '
                'Check source data quality or ETL transformation.')
    return f'Test failed with {cnt_s}. Review the compiled query for details.'

def detect_error_detail(tname, log_lines, view_name):
    """Inspect log context for a test ERROR and return a typed detail string."""
    ctx, in_ctx = [], False
    for ln in log_lines:
        if f'Failure in test {tname}' in ln:
            in_ctx = True; ctx = [ln]; continue
        if in_ctx:
            ctx.append(ln)
            if len(ctx) > 15: break
    ctx_text = ' '.join(ctx)
    if 'TABLE_OR_VIEW_NOT_FOUND' in ctx_text:
        m = re.search(r'TABLE_OR_VIEW_NOT_FOUND[^`]*`([^`]+)`', ctx_text)
        if m:
            missing_full = m.group(1)
            missing_view = missing_full.split('.')[-1]
            if view_name and missing_view != view_name:
                return f'UPSTREAM:{missing_full}'
            return f'VIEW_NOT_FOUND:{missing_view}'
    return ''

all_results = []
if log_file and os.path.isfile(log_file):
    models_by_len = sorted(
        [os.path.splitext(f)[0] for r,d,files in os.walk('models') for f in files if f.endswith('.sql')],
        key=len, reverse=True)
    # build view->folder lookup once
    view_to_folder = {}
    for r, d, files in os.walk('models'):
        for f in files:
            if f.endswith('.sql'):
                view_to_folder[os.path.splitext(f)[0]] = os.path.basename(r)

    def resolve_view(test_name):
        for m in models_by_len:
            if m in test_name:
                return m
        return ''

    def test_category(test_name):
        if 'expect_columns_to_exist' in test_name: return 'Column List Check'
        if test_name.startswith('count_check_') or 'source_count_matches' in test_name: return 'Source Count Check'
        if test_name.startswith('duplicate_check_') or 'no_duplicates' in test_name: return 'Duplicate Check'
        if 'not_null' in test_name:  return 'Not Null Check'
        if 'unique'   in test_name:  return 'Unique Check'
        if 'accepted_values' in test_name: return 'Accepted Values Check'
        if 'relationships' in test_name:   return 'Referential Integrity'
        return 'Schema / DB Error'

    with open(log_file, encoding='utf-8', errors='replace') as f:
        log_lines = f.readlines()

    seen = set()
    for line in log_lines:
        # PASS
        mp = re.search(r'\bPASS\s+(\S+)\s+\[', line)
        if mp:
            tname = mp.group(1)
            view  = resolve_view(tname)
            key   = (view or tname, 'PASS')
            if key not in seen:
                seen.add(key)
                folder = view_to_folder.get(view, '')
                domain, zone, assignee = folder_meta(folder)
                all_results.append({'view': view or tname, 'domain': domain, 'zone': zone,
                                    'category': test_category(tname), 'result': 'PASS',
                                    'count': '', 'tname': tname, 'assignee': assignee})
        # FAIL
        mf = re.search(r'\bFAIL\s+(\d+)\s+(\S+)\s+\[', line)
        if mf:
            cnt, tname = mf.group(1), mf.group(2)
            view = resolve_view(tname)
            key  = (view or tname, 'FAIL')
            if key not in seen:
                seen.add(key)
                folder = view_to_folder.get(view, '')
                domain, zone, assignee = folder_meta(folder)
                all_results.append({'view': view or tname, 'domain': domain, 'zone': zone,
                                    'category': test_category(tname), 'result': 'FAIL',
                                    'count': cnt, 'tname': tname, 'assignee': assignee})
        # ERROR
        me = re.search(r'\bERROR\b\s+(\S+)\s+\[', line)
        if me and 'Completed with' not in line:
            tname = me.group(1)
            view  = resolve_view(tname)
            key   = (view or tname, 'ERROR')
            if key not in seen:
                seen.add(key)
                folder = view_to_folder.get(view, '')
                domain, zone, assignee = folder_meta(folder)
                edetail = detect_error_detail(tname, log_lines, view)
                all_results.append({'view': view or tname, 'domain': domain, 'zone': zone,
                                    'category': test_category(tname), 'result': 'ERROR',
                                    'count': '', 'tname': tname, 'assignee': assignee,
                                    'error_detail': edetail})

# sort: ERRORs first, then FAILs, then PASSes; within each by domain/view
result_order = {'ERROR': 0, 'FAIL': 1, 'PASS': 2}
all_results.sort(key=lambda x: (result_order.get(x['result'], 3), x['domain'], x['view']))

# also isolate failures list for Run Summary counts
failures = [r for r in all_results if r['result'] in ('FAIL', 'ERROR')]

qfont    = Font(name='Courier New', size=9)
top_wrap = Alignment(horizontal='left', vertical='top', wrap_text=True)

if all_results:
    for r, row in enumerate(all_results, 2):
        desc  = describe_result(row['tname'], row['count'], row['result'], row.get('error_detail', ''))
        query = '' if row['result'] == 'PASS' else get_query(row['tname'])
        vals  = [r-1, row['domain'], row['zone'], row['view'], row['category'],
                 row['result'], row['count'], desc, row['assignee'], query]
        if   row['result'] == 'ERROR': bg = err_fill
        elif row['result'] == 'FAIL':  bg = fail_fill
        else:                          bg = pass_fill
        for c, val in enumerate(vals, 1):
            cell = ws2.cell(row=r, column=c, value=val)
            cell.border = thin
            cell.fill   = bg
            if c == 10:
                cell.alignment = top_wrap
                cell.font      = qfont
            elif c in [1, 3, 6, 7]:
                cell.alignment = center
            else:
                cell.alignment = top_wrap
        ws2.row_dimensions[r].height = 60 if row['result'] == 'PASS' else 100
else:
    cell = ws2.cell(row=2, column=1, value='No test results found in log file.')
    cell.font = Font(color='999999', italic=True)
    cell.alignment = left
    ws2.merge_cells('A2:J2')

for i, w in enumerate([5, 18, 6, 45, 22, 10, 12, 55, 22, 95], 1):
    ws2.column_dimensions[get_column_letter(i)].width = w
ws2.freeze_panes = 'A2'

# ── Sheet 3 : Run Summary ───────────────────────────────────────────────────
ws3 = wb.create_sheet('Run Summary')
ws3['A1'] = 'dbt Test Run Summary'
ws3['A1'].font = Font(bold=True, size=14, color='1F4E79')
ws3.merge_cells('A1:B1')
ws3['A3'] = 'Target';    ws3['B3'] = target
ws3['A4'] = 'Run Time';  ws3['B4'] = timestamp
ws3['A5'] = 'Generated'; ws3['B5'] = str(date.today())
ws3['A7'] = 'Metric';    ws3['B7'] = 'Count'
for cell in [ws3['A7'], ws3['B7']]:
    cell.fill = hdr_fill; cell.font = hdr_font; cell.alignment = center; cell.border = thin

fail_count = len([f for f in all_results if f['result'] == 'FAIL'])
err_count  = len([f for f in all_results if f['result'] == 'ERROR'])
pass_count_actual = len([f for f in all_results if f['result'] == 'PASS'])
cov_total   = len(cov_rows)
cov_missing = sum(1 for r in cov_rows if r[7] == 'MISSING')

summary_data = [
    ('Total Tests Run',               total_t,  None),
    ('Passed',                        str(pass_count_actual) if pass_count_actual else pass_t, pass_fill),
    ('Failed (Data Quality Issues)',  str(fail_count), fail_fill if fail_count else pass_fill),
    ('Errors (Compilation/DB)',       str(err_count),  err_fill  if err_count  else pass_fill),
    ('Warnings',                      warn_t,   warn_fill if int(warn_t or 0) else None),
    ('',                              '',        None),
    ('Total Views Configured',        str(cov_total),   None),
    ('Views Fully Covered (4 tests)', str(cov_total - cov_missing), pass_fill),
    ('Views Missing Tests',           str(cov_missing), miss_fill if cov_missing else pass_fill),
]
for i, (label, val, fill) in enumerate(summary_data, 8):
    ca = ws3.cell(row=i, column=1, value=label); ca.border = thin; ca.alignment = left
    cb = ws3.cell(row=i, column=2, value=val);   cb.border = thin; cb.alignment = center
    if fill:
        ca.fill = fill; cb.fill = fill

ws3.column_dimensions['A'].width = 38
ws3.column_dimensions['B'].width = 14
ws3.freeze_panes = 'A8'

wb.save('docs/View_Test_Coverage_Issues.xlsx')
PYEOF

# Copy log to a fixed-name file for email attachment
LOG_FILE_FIXED="logs/dbt-test-results-${TARGET}_execution_log.txt"
cp "$LOG_FILE" "$LOG_FILE_FIXED"

# Send email — convert all paths to absolute Windows paths for Outlook/PowerShell
REPORT_FILE_WIN=$(cygpath -w "$(pwd)/$REPORT_FILE")
LOG_FILE_WIN=$(cygpath -w "$(pwd)/$LOG_FILE_FIXED")
XLSX_FILE_WIN=$(cygpath -w "$(pwd)/$XLSX_FILE")
powershell.exe -ExecutionPolicy Bypass -Command "
try {
    \$outlook = New-Object -ComObject Outlook.Application
    \$mail = \$outlook.CreateItem(0)
    \$mail.To = '$EMAIL'
    \$mail.Subject = 'dbt Tests $TARGET${FOLDER_SUFFIX:+ [$FOLDER_FILTER]} - Pass:$PASS_COUNT Error:$ERROR_COUNT Warn:$WARN_COUNT'
    \$mail.HTMLBody = [System.IO.File]::ReadAllText('$REPORT_FILE_WIN', [System.Text.Encoding]::UTF8)
    if (Test-Path '$LOG_FILE_WIN') {
        \$mail.Attachments.Add('$LOG_FILE_WIN') | Out-Null
    }
    if (Test-Path '$XLSX_FILE_WIN') {
        \$mail.Attachments.Add('$XLSX_FILE_WIN') | Out-Null
    }
    \$mail.Send()
    Write-Host 'Email sent successfully'
    exit 0
} catch {
    Write-Host \"Email failed: \$_\"
    exit 1
}
"

[ $? -eq 0 ] && echo "Email sent to $EMAIL" || echo "Email failed. Open manually: $(pwd)/$REPORT_FILE"

exit $STATUS