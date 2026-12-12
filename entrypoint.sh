#!/bin/bash
set -e

# GitHub Actions injects these automatically as INPUT_* vars
SCAN_TARGET="$(printenv 'INPUT_SCAN-TARGET')"
USER_EMAIL="$(printenv 'INPUT_USER-EMAIL')"
PASSWORD_KEY="$(printenv 'INPUT_PASSWORD-KEY' | tr -d ' ')"
PLATFORM_URL="$(printenv 'INPUT_PLATFORM-URL')"
POST_COMMENT="$(printenv 'INPUT_POST-COMMENT')"
SKIP_COMMENT="$(printenv 'INPUT_SKIP-COMMENT')"
REGEX_FILE="$(printenv 'INPUT_REGEX-FILE')"
CONFIG_FILE="$(printenv 'INPUT_CONFIG-FILE')"
REPORT_FILE="$(printenv 'INPUT_REPORT-FILE')"
SECRET_MANAGER="$(printenv 'INPUT_SECRET-MANAGER')"
CONTACT_HELP="$(printenv 'INPUT_CONTACT-HELP')"
LABEL="$(printenv 'INPUT_LABEL')"
SHOW_MATCHED="$(printenv 'INPUT_SHOW-MATCHED-SECRET-ON-LOGS')"
DEBUG="$(printenv 'INPUT_DEBUG')"
REPORT_FORMAT="$(printenv 'INPUT_REPORT-FORMAT')"
TIMEOUT="$(printenv 'INPUT_TIMEOUT')"
LIMIT="$(printenv 'INPUT_LIMIT')"
INSECURE="$(printenv 'INPUT_INSECURE')"
MAP="$(printenv 'INPUT_MAP')"
MAP_FILE="$(printenv 'INPUT_MAP-FILE')"
SCOPE="$(printenv 'INPUT_SCOPE')"
OWNER="$(printenv 'INPUT_OWNER')"
REPO="$(printenv 'INPUT_REPO')"
BRANCH="$(printenv 'INPUT_BRANCH')"
PRIVATE="$(printenv 'INPUT_PRIVATE')"
AI_ANALYSIS="$(printenv 'INPUT_AI-ANALYSIS')"
N0S1_API_KEY="$(printenv 'INPUT_N0S1-API-KEY' | tr -d ' ')"
REPORT_UUID="$(printenv 'INPUT_REPORT-UUID' | tr -d ' ')"
WAIT="$(printenv 'INPUT_WAIT' | tr -d ' ')"
ALLOW_SECRET_UPLOAD="$(printenv 'INPUT_ALLOW-SECRET-UPLOAD')"
CLONE="$(printenv 'INPUT_CLONE')"
SCAN_PATH="$(printenv 'INPUT_PATH')"
GIT_BRANCHES="$(printenv 'INPUT_GIT-BRANCHES')"
GIT_HISTORY="$(printenv 'INPUT_GIT-HISTORY')"
EXCLUDE="$(printenv 'INPUT_EXCLUDE')"
NO_DEFAULT_EXCLUDES="$(printenv 'INPUT_NO-DEFAULT-EXCLUDES')"
MAX_ITEMS="$(printenv 'INPUT_MAX-ITEMS' | tr -d ' ')"

# The newer switches take true/yes/1/on; "false" or empty leaves them off.
is_true() {
    case "$(echo "$1" | tr '[:upper:]' '[:lower:]' | tr -d ' ')" in
        true|yes|1|on) return 0 ;;
        *) return 1 ;;
    esac
}

# Options that only one kind of scan-target accepts: fail with a clear message
# instead of n0s1's "unrecognized arguments".
only_for() {  # only_for <input name> <value> <scan targets...>
    local input="$1" value="$2"; shift 2
    [ -z "$value" ] && return 0
    for target in "$@"; do [ "$SCAN_TARGET" = "$target" ] && return 0; done
    echo "::error::The '$input' input applies to scan-target: $* (got: $SCAN_TARGET)"
    exit 1
}
only_for clone "$CLONE" github_scan gitlab_scan
only_for path "$SCAN_PATH" local_scan
only_for git-branches "$GIT_BRANCHES" local_scan
only_for git-history "$GIT_HISTORY" local_scan github_scan gitlab_scan
if [ "$SCAN_TARGET" != "local_scan" ] && is_true "$GIT_HISTORY" && ! is_true "$CLONE"; then
    echo "::error::The 'git-history' input needs 'clone: true' for scan-target: $SCAN_TARGET (the history is read from a clone)"
    exit 1
fi
only_for exclude "$EXCLUDE" local_scan
only_for no-default-excludes "$NO_DEFAULT_EXCLUDES" local_scan

ARGS=""
[ -n "$USER_EMAIL" ]     && ARGS="$ARGS --email $USER_EMAIL"
[ -n "$PASSWORD_KEY" ]   && ARGS="$ARGS --api-key $PASSWORD_KEY"
[ -n "$PLATFORM_URL" ]   && ARGS="$ARGS --server $PLATFORM_URL"
[ -n "$POST_COMMENT" ]   && ARGS="$ARGS --post-comment"
[ -n "$SKIP_COMMENT" ]   && ARGS="$ARGS --skip-comment"
[ -n "$REGEX_FILE" ]     && ARGS="$ARGS --regex-file $REGEX_FILE"
[ -n "$CONFIG_FILE" ]    && ARGS="$ARGS --config-file $CONFIG_FILE"
[ -n "$REPORT_FILE" ]    && ARGS="$ARGS --report-file $REPORT_FILE"
[ -n "$SECRET_MANAGER" ] && ARGS="$ARGS --secret-manager $SECRET_MANAGER"
[ -n "$CONTACT_HELP" ]   && ARGS="$ARGS --contact-help $CONTACT_HELP"
[ -n "$LABEL" ]          && ARGS="$ARGS --label $LABEL"
[ -n "$SHOW_MATCHED" ]   && ARGS="$ARGS --show-matched-secret-on-logs"
[ -n "$DEBUG" ]          && ARGS="$ARGS --debug"
[ -n "$REPORT_FORMAT" ]  && ARGS="$ARGS --report-format $REPORT_FORMAT"
[ -n "$TIMEOUT" ]        && ARGS="$ARGS --timeout $TIMEOUT"
[ -n "$LIMIT" ]          && ARGS="$ARGS --limit $LIMIT"
[ -n "$INSECURE" ]       && ARGS="$ARGS --insecure"
[ -n "$MAP" ]            && ARGS="$ARGS --map $MAP"
[ -n "$MAP_FILE" ]       && ARGS="$ARGS --map-file $MAP_FILE"
[ -n "$SCOPE" ]          && ARGS="$ARGS --scope $SCOPE"
[ -n "$OWNER" ]          && ARGS="$ARGS --owner $OWNER"
[ -n "$REPO" ]           && ARGS="$ARGS --repo $REPO"
[ -n "$BRANCH" ]         && ARGS="$ARGS --branch $BRANCH"
[ -n "$PRIVATE" ]        && ARGS="$ARGS --private"
[ -n "$AI_ANALYSIS" ]    && ARGS="$ARGS --ai-analysis"
[ -n "$N0S1_API_KEY" ]   && ARGS="$ARGS --n0s1-api-key $N0S1_API_KEY"
[ -n "$REPORT_UUID" ]   && ARGS="$ARGS --report-uuid $REPORT_UUID"
[ -n "$WAIT" ]               && ARGS="$ARGS --wait $WAIT"
[ -n "$ALLOW_SECRET_UPLOAD" ] && ARGS="$ARGS --allow-secret-upload"
is_true "$CLONE"               && ARGS="$ARGS --clone"
is_true "$GIT_HISTORY"         && ARGS="$ARGS --git-history"
if [ "$SCAN_TARGET" = "local_scan" ]; then
    ARGS="$ARGS --path ${SCAN_PATH:-${GITHUB_WORKSPACE:-.}}"
    is_true "$GIT_BRANCHES"        && ARGS="$ARGS --git-branches"
    is_true "$NO_DEFAULT_EXCLUDES" && ARGS="$ARGS --no-default-excludes"
    IFS=',' read -ra EXCLUDES <<< "$EXCLUDE"
    for name in "${EXCLUDES[@]}"; do
        name="$(echo "$name" | tr -d ' ')"
        [ -n "$name" ] && ARGS="$ARGS --exclude $name"
    done
fi
[ -n "$MAX_ITEMS" ]            && ARGS="$ARGS --max-items $MAX_ITEMS"

LOG_MSG="Running n0s1 with options: n0s1 ${SCAN_TARGET} ${ARGS}"
if [ -n "$PASSWORD_KEY" ]; then
    LOG_MSG="$(echo "$LOG_MSG" | sed "s/$PASSWORD_KEY/<REDACTED>/g")"
fi
if [ -n "$N0S1_API_KEY" ]; then
    LOG_MSG="$(echo "$LOG_MSG" | sed "s/$N0S1_API_KEY/<REDACTED>/g")"
fi
echo "$LOG_MSG"
n0s1 ${SCAN_TARGET} ${ARGS}