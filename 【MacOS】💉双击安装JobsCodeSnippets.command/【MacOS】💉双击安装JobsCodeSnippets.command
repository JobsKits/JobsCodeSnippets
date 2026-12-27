#!/bin/zsh
# 脚本自述：
# - 脚本名称：【MacOS】💉双击安装JobsCodeSnippets.command
# - 核心用途：从配置仓离线注入代码片段、根 README、配套文件和独立 Git 历史。
# - 影响范围：仅替换当前用户的 Xcode CodeSnippets，保留旧目录和回退记录。
# - 运行提示：先确认再执行，按 Ctrl+C 取消。运行态负责提交和推送。
# shell: zsh

# >>> Jobs terminal style protection v1 >>>
# 临时保护当前终端配色，业务进程自行管理原有退出清理。
jobs_terminal_style_run() {
    # 无法可靠保存原色时，沿用脚本已有的纯文本约定。
    jobs_terminal_style_plain() {
        PLAIN_OUTPUT=1
        NO_COLOR=1
        FORCE_COLOR=0
        CLICOLOR=0
        ANSI_COLORS_DISABLED=1
        npm_config_color=false
        export PLAIN_OUTPUT NO_COLOR FORCE_COLOR CLICOLOR ANSI_COLORS_DISABLED npm_config_color
        if "$@"; then
            jobs_style_exit_status=0
        else
            jobs_style_exit_status=$?
        fi
        exit "$jobs_style_exit_status"
    }
    if [ ! -t 0 ] || [ ! -t 1 ] || [ -z "${TERM:-}" ] ||
       [ "${TERM:-}" = dumb ] || [ "${NO_COLOR+x}" = x ] ||
       [ "${PLAIN_OUTPUT:-0}" = 1 ] || [ "${IS_SOURCETREE_RUNTIME:-0}" = 1 ] ||
       env | LC_ALL=C grep -qiE '^(SOURCETREE|SOURCE_TREE)'; then
        if "$@"; then
            jobs_style_exit_status=0
        else
            jobs_style_exit_status=$?
        fi
        exit "$jobs_style_exit_status"
    fi
    if [ -n "${TMUX:-}${STY:-}" ]; then
        jobs_terminal_style_plain "$@"
    fi
    jobs_style_tty=$(tty 2>/dev/null) || jobs_terminal_style_plain "$@"
    if ! ps -o pgid= -o tpgid= -p "$$" 2>/dev/null |
         LC_ALL=C awk 'NF == 2 && $1 == $2 && $1 > 0 { foreground = 1 } END { exit !foreground }'; then
        jobs_terminal_style_plain "$@"
    fi
    case ${JOBS_TERMINAL_STYLE_OWNER:-} in
        ''|*[!0-9]*) ;;
        *)
            if [ "${JOBS_TERMINAL_STYLE_TTY:-}" = "$jobs_style_tty" ] &&
               kill -0 "$JOBS_TERMINAL_STYLE_OWNER" 2>/dev/null; then
                if "$@"; then
                    jobs_style_exit_status=0
                else
                    jobs_style_exit_status=$?
                fi
                exit "$jobs_style_exit_status"
            fi
            ;;
    esac
    jobs_style_stty=$(stty -g 2>/dev/null < /dev/tty) || jobs_terminal_style_plain "$@"
    jobs_style_saved=''
    jobs_style_saved_rows=''
    jobs_style_original_rows=''
    jobs_style_applied_rows=''
    jobs_style_changed=0
    jobs_style_applied_complete=0
    jobs_style_query_active=0
    jobs_style_recovery=''
    jobs_style_exit_status=0
    jobs_style_esc=$(printf '\033')
    jobs_style_bel=$(printf '\007')
    # 完整颜色帧有界重发；设置核验与退出恢复容忍帧外回车和明确方向键。
    jobs_terminal_style_query() {
        jobs_style_query_key=$1
        jobs_style_reply=''
        jobs_style_query_buffer=''
        jobs_style_query_target_reply=''
        jobs_style_query_target_normalized=''
        jobs_style_query_target_rgb=''
        jobs_style_query_st="${jobs_style_esc}\\"
        jobs_style_query_stale_count=0
        jobs_style_query_phase=${2:-strict}
        jobs_style_query_cr=$(printf '\r')
        jobs_style_query_lf=$(printf '\n.')
        jobs_style_query_lf=${jobs_style_query_lf%.}
        jobs_style_query_failure='未收到目标颜色的完整答复（最多 3 次查询，每次约 2 秒）'
        for jobs_style_query_round in 1 2 3; do
            printf '\033]%s;?\007' "$jobs_style_query_key" > /dev/tty || {
                jobs_style_query_failure='无法向原终端发送配色查询'
                return 1
            }
            for jobs_style_attempt in 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16 17 18 19 20; do
                # 哨兵保留末尾换行，不能把只有回车的键盘输入误当成无答复。
                jobs_style_piece=$(dd bs=256 count=1 2>/dev/null < /dev/tty; printf '.')
                jobs_style_piece=${jobs_style_piece%.}
                jobs_style_query_buffer=$jobs_style_query_buffer$jobs_style_piece
                while [ -n "$jobs_style_query_buffer" ]; do
                    # 设置核验与退出恢复阶段允许帧外的明确控制键，普通文字仍然失败。
                    if [ "$jobs_style_query_phase" = cleanup ] || [ "$jobs_style_query_phase" = applied ]; then
                        jobs_style_query_control_sequence=''
                        jobs_style_query_control_partial=0
                        case $jobs_style_query_buffer in
                            "$jobs_style_query_cr"*) jobs_style_query_control_sequence=$jobs_style_query_cr ;;
                            "$jobs_style_query_lf"*) jobs_style_query_control_sequence=$jobs_style_query_lf ;;
                        esac
                        if [ -z "$jobs_style_query_control_sequence" ]; then
                            for jobs_style_query_direction in A B C D; do
                                for jobs_style_query_control_candidate in \
                                    "${jobs_style_esc}[${jobs_style_query_direction}" \
                                    "${jobs_style_esc}O${jobs_style_query_direction}" \
                                    "${jobs_style_esc}[1;2${jobs_style_query_direction}" \
                                    "${jobs_style_esc}[1;3${jobs_style_query_direction}" \
                                    "${jobs_style_esc}[1;4${jobs_style_query_direction}" \
                                    "${jobs_style_esc}[1;5${jobs_style_query_direction}" \
                                    "${jobs_style_esc}[1;6${jobs_style_query_direction}" \
                                    "${jobs_style_esc}[1;7${jobs_style_query_direction}" \
                                    "${jobs_style_esc}[1;8${jobs_style_query_direction}"; do
                                    case $jobs_style_query_buffer in
                                        "$jobs_style_query_control_candidate"*)
                                            jobs_style_query_control_sequence=$jobs_style_query_control_candidate
                                            break 2
                                            ;;
                                    esac
                                    case $jobs_style_query_control_candidate in
                                        "$jobs_style_query_buffer"*) jobs_style_query_control_partial=1 ;;
                                    esac
                                done
                            done
                        fi
                        if [ -n "$jobs_style_query_control_sequence" ]; then
                            jobs_style_phase_control_keys=$(( ${jobs_style_phase_control_keys:-0} + 1 ))
                            if [ "$jobs_style_phase_control_keys" -gt 64 ]; then
                                jobs_style_query_failure='本阶段已识别控制键超过 64 个，已停止自动恢复'
                                return 1
                            fi
                            jobs_style_query_buffer=${jobs_style_query_buffer#"$jobs_style_query_control_sequence"}
                            continue
                        fi
                        if [ "$jobs_style_query_control_partial" = 1 ]; then
                            break
                        fi
                    fi
                    case $jobs_style_query_buffer in
                        "$jobs_style_esc"|"$jobs_style_esc]") break ;;
                        "$jobs_style_esc]"*) ;;
                        *) jobs_style_query_failure='收到非配色查询输入，已停止读取'; return 1 ;;
                    esac
                    jobs_style_query_head=''
                    jobs_style_query_terminator=''
                    case $jobs_style_query_buffer in
                        *"$jobs_style_bel"*)
                            jobs_style_query_head=${jobs_style_query_buffer%%"$jobs_style_bel"*}
                            jobs_style_query_terminator=$jobs_style_bel
                            ;;
                    esac
                    case $jobs_style_query_buffer in
                        *"$jobs_style_query_st"*)
                            jobs_style_query_st_head=${jobs_style_query_buffer%%"$jobs_style_query_st"*}
                            if [ -z "$jobs_style_query_terminator" ] ||
                               [ "${#jobs_style_query_st_head}" -lt "${#jobs_style_query_head}" ]; then
                                jobs_style_query_head=$jobs_style_query_st_head
                                jobs_style_query_terminator=$jobs_style_query_st
                            fi
                            ;;
                    esac
                    [ -n "$jobs_style_query_terminator" ] || break
                    jobs_style_query_frame=$jobs_style_query_head$jobs_style_query_terminator
                    jobs_style_query_buffer=${jobs_style_query_buffer#"$jobs_style_query_frame"}
                    jobs_style_query_body=${jobs_style_query_head#"$jobs_style_esc]"}
                    case $jobs_style_query_body in
                        *';rgb:'*) ;;
                        *) jobs_style_query_failure='配色答复格式或 RGB 数据无效'; return 1 ;;
                    esac
                    jobs_style_query_frame_key=${jobs_style_query_body%%';rgb:'*}
                    case $jobs_style_query_frame_key in
                        10|11|12|'4;'[0-9]|'4;1'[0-5]) ;;
                        *) jobs_style_query_failure='收到不属于本次颜色协议的答复'; return 1 ;;
                    esac
                    jobs_style_query_frame_rgb=${jobs_style_query_body#"$jobs_style_query_frame_key;rgb:"}
                    jobs_style_query_frame_normalized=$(printf '%s\n' "$jobs_style_query_frame_rgb" | LC_ALL=C awk -F/ '
                        BEGIN { valid = 1 }
                        NR != 1 || NF != 3 { valid = 0; exit }
                        {
                            for (i = 1; i <= 3; i++) {
                                h = tolower($i)
                                if (length(h) < 1 || length(h) > 4 || h ~ /[^0-9a-f]/) {
                                    valid = 0
                                    exit
                                }
                                n = 0
                                for (j = 1; j <= length(h); j++) n = n * 16 + index("0123456789abcdef", substr(h, j, 1)) - 1
                                value[i] = int(n * 65535 / (16 ^ length(h) - 1) + 0.5)
                            }
                        }
                        END {
                            if (!valid || NR != 1) exit 1
                            printf "%d/%d/%d", value[1], value[2], value[3]
                        }
                    ')
                    if [ -z "$jobs_style_query_frame_normalized" ]; then
                        jobs_style_query_failure='配色答复格式或 RGB 数据无效'
                        return 1
                    fi
                    if [ "$jobs_style_query_frame_key" = "$jobs_style_query_key" ]; then
                        if [ -n "$jobs_style_query_target_reply" ] &&
                           [ "$jobs_style_query_target_normalized" != "$jobs_style_query_frame_normalized" ]; then
                            jobs_style_query_failure='同一颜色的重复答复不一致，已停止自动恢复'
                            return 1
                        fi
                        jobs_style_query_target_reply=$jobs_style_query_frame
                        jobs_style_query_target_normalized=$jobs_style_query_frame_normalized
                        jobs_style_query_target_rgb=$jobs_style_query_frame_rgb
                    else
                        jobs_style_query_stale_count=$((jobs_style_query_stale_count + 1))
                        if [ "$jobs_style_query_stale_count" -gt 128 ]; then
                            jobs_style_query_failure='收到过多旧颜色答复，已停止读取'
                            return 1
                        fi
                    fi
                done
                if [ -n "$jobs_style_query_target_reply" ] && [ -z "$jobs_style_query_buffer" ]; then
                    jobs_style_reply=$jobs_style_query_target_reply
                    jobs_style_normalized=$jobs_style_query_target_normalized
                    jobs_style_rgb=$jobs_style_query_target_rgb
                    return 0
                fi
            done
            # 残缺帧不能通过重发拼成另一个答复，更不能被当成键盘空输入。
            if [ -n "$jobs_style_query_buffer" ]; then
                jobs_style_query_failure='配色答复帧不完整，已停止自动恢复'
                return 1
            fi
        done
        return 1
    }
    # 查询可用不代表终端允许改色，按目标值核对实际生效结果。
    jobs_terminal_style_accepts_target() {
        jobs_style_requested_hex=''
        case $1 in
            10|12) jobs_style_requested_hex=ffffff ;;
            11) jobs_style_requested_hex=000000 ;;
            '4;'*)
                jobs_style_requested_index=0
                for jobs_style_requested_color in 000000 ff5f56 5fd787 ffd75f 5fafff d787ff 5fd7ff eeeeee 9e9e9e ff8787 87ffaf ffff87 87bfff ffafff afffff ffffff; do
                    if [ "4;$jobs_style_requested_index" = "$1" ]; then
                        jobs_style_requested_hex=$jobs_style_requested_color
                        break
                    fi
                    jobs_style_requested_index=$((jobs_style_requested_index + 1))
                done
                ;;
        esac
        [ -n "$jobs_style_requested_hex" ] || return 1
        printf '%s|%s\n' "$jobs_style_normalized" "$jobs_style_requested_hex" | LC_ALL=C awk -F'|' '
            function hexbyte(h) {
                return (index("0123456789abcdef", substr(h, 1, 1)) - 1) * 16 + index("0123456789abcdef", substr(h, 2, 1)) - 1
            }
            {
                if (split($1, actual, "/") != 3 || length($2) != 6) exit 1
                for (i = 1; i <= 3; i++) {
                    difference = actual[i] - hexbyte(substr($2, i * 2 - 1, 2)) * 257
                    if (difference < -255 || difference > 255) exit 1
                }
            }
        '
    }
    # 核验中断时重新读取当前值，只撤回仍等于本轮目标值的颜色。
    jobs_terminal_style_rollback() {
        jobs_style_rollback_issue='无法读取或设置原终端输入模式'
        jobs_style_rollback_safe=''
        jobs_style_rollback_conflicts=''
        jobs_style_phase_control_keys=0
        jobs_style_stty=$(stty -g 2>/dev/null < /dev/tty) || jobs_style_stty=''
        if [ -n "$jobs_style_stty" ] && stty -echo -icanon min 0 time 1 2>/dev/null < /dev/tty; then
            jobs_style_query_active=1
            jobs_style_rollback_ok=1
            while IFS='|' read -r jobs_style_key jobs_style_original_normalized jobs_style_original; do
                [ -n "$jobs_style_key" ] || continue
                if ! jobs_terminal_style_query "$jobs_style_key" cleanup; then
                    jobs_style_rollback_ok=0
                    jobs_style_rollback_issue="回退颜色项 $jobs_style_key：$jobs_style_query_failure"
                    break
                fi
                if [ "$jobs_style_normalized" = "$jobs_style_original_normalized" ]; then
                    continue
                elif jobs_terminal_style_accepts_target "$jobs_style_key"; then
                    jobs_style_rollback_safe=$jobs_style_rollback_safe$jobs_style_original
                else
                    jobs_style_rollback_conflicts="$jobs_style_rollback_conflicts $jobs_style_key"
                fi
            done <<JOBS_STYLE_ROLLBACK
$jobs_style_original_rows
JOBS_STYLE_ROLLBACK
            stty "$jobs_style_stty" 2>/dev/null < /dev/tty || { jobs_style_rollback_ok=0; jobs_style_rollback_issue='无法恢复原终端输入模式'; }
            jobs_style_query_active=0
            if [ "$jobs_style_rollback_ok" = 1 ] && printf '%s\033[0m' "$jobs_style_rollback_safe" > /dev/tty; then
                if [ -z "$jobs_style_rollback_conflicts" ]; then
                    rm -f "$jobs_style_recovery"
                    rmdir "${jobs_style_recovery%/*}" 2>/dev/null || :
                    return 0
                fi
                printf '检测到运行期间的配色变更，已保留这些项：%s\n' "$jobs_style_rollback_conflicts" >&2
                jobs_style_rollback_issue="核验中断后检测到其它配色变更：$jobs_style_rollback_conflicts"
            fi
        fi
        printf '终端配色未能安全自动恢复（%s）；确认覆盖当前配色后可运行：sh "%s"\n' "$jobs_style_rollback_issue" "$jobs_style_recovery" >&2
        return 1
    }
    # 检测到后续改色时只恢复仍由本次保护持有的项，保留独立恢复入口。
    jobs_terminal_style_cleanup() {
        jobs_style_result=$1
        trap '' HUP INT TERM
        if [ "$jobs_style_query_active" = 1 ]; then
            stty "$jobs_style_stty" 2>/dev/null < /dev/tty || :
            jobs_style_query_active=0
        fi
        if [ "$jobs_style_changed" = 1 ] && [ "$jobs_style_applied_complete" != 1 ]; then
            if jobs_terminal_style_rollback; then
                jobs_style_changed=0
            else
                [ "$jobs_style_result" -ne 0 ] || jobs_style_result=1
            fi
            if [ "${2:-}" = continue ]; then
                jobs_style_cleanup_status=$jobs_style_result
                return 0
            fi
            exit "$jobs_style_result"
        fi
        if [ "$jobs_style_changed" = 1 ]; then
            jobs_style_cleanup_ok=0
            jobs_style_cleanup_issue='无法读取或设置原终端输入模式，或临时配色未完成核验'
            jobs_style_conflicts=''
            jobs_style_restore_safe=''
            jobs_style_phase_control_keys=0
            if [ "$jobs_style_applied_complete" = 1 ]; then
                jobs_style_stty=$(stty -g 2>/dev/null < /dev/tty) || jobs_style_stty=''
                if [ -n "$jobs_style_stty" ] && stty -echo -icanon min 0 time 1 2>/dev/null < /dev/tty; then
                    jobs_style_query_active=1
                    jobs_style_cleanup_ok=1
                    while IFS='|' read -r jobs_style_key jobs_style_expected jobs_style_original; do
                        [ -n "$jobs_style_key" ] || continue
                        if ! jobs_terminal_style_query "$jobs_style_key" cleanup; then
                            jobs_style_cleanup_ok=0
                            jobs_style_cleanup_issue="颜色项 $jobs_style_key：$jobs_style_query_failure"
                            break
                        fi
                        if [ "$jobs_style_normalized" = "$jobs_style_expected" ]; then
                            jobs_style_restore_safe=$jobs_style_restore_safe$jobs_style_original
                        else
                            jobs_style_conflicts="$jobs_style_conflicts $jobs_style_key"
                        fi
                    done <<JOBS_STYLE_APPLIED
$jobs_style_applied_rows
JOBS_STYLE_APPLIED
                    stty "$jobs_style_stty" 2>/dev/null < /dev/tty || { jobs_style_cleanup_ok=0; jobs_style_cleanup_issue='无法恢复原终端输入模式'; }
                    jobs_style_query_active=0
                fi
            fi
            if [ "$jobs_style_cleanup_ok" = 1 ] && printf '%s\033[0m' "$jobs_style_restore_safe" > /dev/tty; then
                if [ -z "$jobs_style_conflicts" ]; then
                    rm -f "$jobs_style_recovery"
                    rmdir "${jobs_style_recovery%/*}" 2>/dev/null || :
                else
                    printf '检测到运行期间的配色变更，已保留这些项：%s\n' "$jobs_style_conflicts" >&2
                    printf '确认要覆盖后续改色时才使用恢复入口：sh "%s"\n' "$jobs_style_recovery" >&2
                    [ "$jobs_style_result" -ne 0 ] || jobs_style_result=1
                fi
            else
                printf '终端配色未能安全自动恢复（%s）；确认覆盖当前配色后可运行：sh "%s"\n' "$jobs_style_cleanup_issue" "$jobs_style_recovery" >&2
                [ "$jobs_style_result" -ne 0 ] || jobs_style_result=1
            fi
        fi
        if [ "${2:-}" = continue ]; then
            jobs_style_cleanup_status=$jobs_style_result
            return 0
        fi
        exit "$jobs_style_result"
    }
    trap 'jobs_terminal_style_cleanup "$jobs_style_exit_status"' 0
    trap 'jobs_style_exit_status=129; jobs_terminal_style_cleanup 129 continue; jobs_style_changed=0; exit 129' HUP
    trap 'jobs_style_exit_status=130; jobs_terminal_style_cleanup 130 continue; jobs_style_changed=0; exit 130' INT
    trap 'jobs_style_exit_status=143; jobs_terminal_style_cleanup 143 continue; jobs_style_changed=0; exit 143' TERM
    if ! stty -echo -icanon min 0 time 1 2>/dev/null < /dev/tty; then
        jobs_terminal_style_plain "$@"
    fi
    jobs_style_query_active=1
    jobs_style_probe_ok=1
    for jobs_style_key in 10 11 12 '4;0' '4;1' '4;2' '4;3' '4;4' '4;5' '4;6' '4;7' '4;8' '4;9' '4;10' '4;11' '4;12' '4;13' '4;14' '4;15'; do
        if ! jobs_terminal_style_query "$jobs_style_key"; then
            jobs_style_probe_ok=0
            break
        fi
        jobs_style_saved=$jobs_style_saved$jobs_style_reply
        jobs_style_original_rows="$jobs_style_original_rows$jobs_style_key|$jobs_style_normalized|$jobs_style_reply
"
        jobs_style_saved_rows="$jobs_style_saved_rows$jobs_style_key|$jobs_style_reply
"
    done
    stty "$jobs_style_stty" 2>/dev/null < /dev/tty || { jobs_style_exit_status=1; exit 1; }
    jobs_style_query_active=0
    if [ "$jobs_style_probe_ok" != 1 ]; then
        printf '%s\n' '终端不支持完整配色保存，或启动时收到其它输入；保留原配色并使用纯文本。' >&2
        jobs_terminal_style_plain "$@"
    fi
    jobs_style_recovery_dir=$(umask 077; mktemp -d "${TMPDIR:-/tmp}/jobs-terminal-style.XXXXXX") || jobs_terminal_style_plain "$@"
    jobs_style_recovery=$jobs_style_recovery_dir/restore.sh
    if ! (umask 077; {
        printf '#!/bin/sh\n'
        printf '[ -t 0 ] && [ "$(tty)" = '\''%s'\'' ] || { printf '\''请在原终端运行恢复入口。\\n'\'' >&2; exit 1; }\n' "$jobs_style_tty"
        printf 'printf '\''本操作会覆盖此终端当前配色。确认恢复脚本启动前的配色，请输入 YES：'\'' >&2\n'
        printf 'IFS= read -r jobs_restore_choice\n[ "$jobs_restore_choice" = YES ] || exit 1\n'
        printf 'printf '\''%%s\\033[0m'\'' '\''%s'\'' > /dev/tty\n' "$jobs_style_saved"
    } > "$jobs_style_recovery"); then
        printf '%s\n' '无法保存终端配色恢复入口；保留原配色并使用纯文本。' >&2
        jobs_terminal_style_plain "$@"
    fi
    printf '正在准备本次终端临时配色；强退后恢复入口：sh "%s"\n' "$jobs_style_recovery" >&2
    jobs_style_changed=1
    printf '\033]10;#ffffff\007\033]11;#000000\007\033]12;#ffffff\007' > /dev/tty
    jobs_style_index=0
    for jobs_style_color in 000000 ff5f56 5fd787 ffd75f 5fafff d787ff 5fd7ff eeeeee 9e9e9e ff8787 87ffaf ffff87 87bfff ffafff afffff ffffff; do
        printf '\033]4;%s;#%s\007' "$jobs_style_index" "$jobs_style_color" > /dev/tty
        jobs_style_index=$((jobs_style_index + 1))
    done
    printf '\033[0m' > /dev/tty
    jobs_style_stty=$(stty -g 2>/dev/null < /dev/tty) || { jobs_style_exit_status=1; exit 1; }
    stty -echo -icanon min 0 time 1 2>/dev/null < /dev/tty || { jobs_style_exit_status=1; exit 1; }
    jobs_style_query_active=1
    jobs_style_probe_ok=1
    jobs_style_targets_ok=1
    jobs_style_phase_control_keys=0
    while IFS='|' read -r jobs_style_key jobs_style_original; do
        [ -n "$jobs_style_key" ] || continue
        if ! jobs_terminal_style_query "$jobs_style_key" applied; then
            jobs_style_probe_ok=0
            break
        fi
        jobs_style_applied_rows="$jobs_style_applied_rows$jobs_style_key|$jobs_style_normalized|$jobs_style_original
"
        if ! jobs_terminal_style_accepts_target "$jobs_style_key"; then
            jobs_style_targets_ok=0
        fi
    done <<JOBS_STYLE_ORIGINAL
$jobs_style_saved_rows
JOBS_STYLE_ORIGINAL
    stty "$jobs_style_stty" 2>/dev/null < /dev/tty || { jobs_style_exit_status=1; exit 1; }
    jobs_style_query_active=0
    if [ "$jobs_style_probe_ok" != 1 ]; then
        printf '临时配色核验失败（颜色项 %s：%s），正在核对原色恢复。\n' "$jobs_style_key" "$jobs_style_query_failure" >&2
        jobs_terminal_style_cleanup 0 continue
        jobs_style_changed=0
        if [ "$jobs_style_cleanup_status" != 0 ]; then
            jobs_style_exit_status=1
            exit 1
        fi
        trap 'jobs_style_exit_status=129; jobs_terminal_style_cleanup 129 continue; jobs_style_changed=0; exit 129' HUP
        trap 'jobs_style_exit_status=130; jobs_terminal_style_cleanup 130 continue; jobs_style_changed=0; exit 130' INT
        trap 'jobs_style_exit_status=143; jobs_terminal_style_cleanup 143 continue; jobs_style_changed=0; exit 143' TERM
        printf '%s\n' '已恢复原配色并使用纯文本。' >&2
        jobs_terminal_style_plain "$@"
    fi
    if [ "$jobs_style_targets_ok" != 1 ]; then
        jobs_terminal_style_cleanup 0 continue
        jobs_style_changed=0
        if [ "$jobs_style_cleanup_status" != 0 ]; then
            jobs_style_exit_status=1
            exit 1
        fi
        trap 'jobs_style_exit_status=129; jobs_terminal_style_cleanup 129 continue; jobs_style_changed=0; exit 129' HUP
        trap 'jobs_style_exit_status=130; jobs_terminal_style_cleanup 130 continue; jobs_style_changed=0; exit 130' INT
        trap 'jobs_style_exit_status=143; jobs_terminal_style_cleanup 143 continue; jobs_style_changed=0; exit 143' TERM
        printf '%s\n' '终端未接受本次配色，已恢复原配色并使用纯文本。' >&2
        jobs_terminal_style_plain "$@"
    fi
    jobs_style_applied_complete=1
    printf '%s\n' '本次终端已临时使用黑底白字。' >&2
    JOBS_TERMINAL_STYLE_TTY=$jobs_style_tty
    JOBS_TERMINAL_STYLE_OWNER=$$
    export JOBS_TERMINAL_STYLE_TTY JOBS_TERMINAL_STYLE_OWNER
    if "$@"; then
        jobs_style_exit_status=0
    else
        jobs_style_exit_status=$?
    fi
    exit "$jobs_style_exit_status"
}
# 仅监督直接执行的入口；被 source 时不切换配色、不重新执行业务。
jobs_terminal_style_bootstrap() {
    jobs_style_bootstrap_script=$1
    shift
    if [ -n "${ZSH_VERSION:-}" ]; then
        case ${ZSH_EVAL_CONTEXT:-} in
            *:file|*:file:*) return 0 ;;
        esac
    elif [ -n "${BASH_VERSION:-}" ] && [ "${BASH_SOURCE:-$jobs_style_bootstrap_script}" != "$jobs_style_bootstrap_script" ]; then
        return 0
    fi
    if [ "${JOBS_TERMINAL_STYLE_REEXEC:-}" = "$jobs_style_bootstrap_script" ]; then
        unset JOBS_TERMINAL_STYLE_REEXEC
        return 0
    fi
    if [ ! -t 0 ] || [ ! -t 1 ] || [ -z "${TERM:-}" ] ||
       [ "${TERM:-}" = dumb ] || [ "${NO_COLOR+x}" = x ] ||
       [ "${PLAIN_OUTPUT:-0}" = 1 ] || [ "${IS_SOURCETREE_RUNTIME:-0}" = 1 ] ||
       [ -n "${TMUX:-}${STY:-}" ] ||
       env | LC_ALL=C grep -qiE '^(SOURCETREE|SOURCE_TREE)'; then
        return 0
    fi
    # Apple 终端支持 ANSI 文字颜色，跳过可能失答并吞掉按键的调色板查询。
    [ "${TERM_PROGRAM:-}" = Apple_Terminal ] && return 0
    case ${JOBS_TERMINAL_STYLE_OWNER:-} in
        ''|*[!0-9]*) ;;
        *)
            if kill -0 "$JOBS_TERMINAL_STYLE_OWNER" 2>/dev/null &&
               [ "${JOBS_TERMINAL_STYLE_TTY:-}" = "$(tty 2>/dev/null)" ]; then
                return 0
            fi
            ;;
    esac
    JOBS_TERMINAL_STYLE_REEXEC=$jobs_style_bootstrap_script
    export JOBS_TERMINAL_STYLE_REEXEC
    jobs_terminal_style_run /bin/zsh "$jobs_style_bootstrap_script" "$@"
    jobs_style_bootstrap_result=$?
    exit "$jobs_style_bootstrap_result"
}
jobs_terminal_style_bootstrap "$0" "$@"
# <<< Jobs terminal style protection v1 <<<

# 仅渲染自述：标题绿色加粗，正文绿色常规字重；非彩色终端输出纯文本。
# JOBS_INPUT_CHOICE_STYLE_BEGIN
# 只展示提示选项；不读取答案、不改变默认值、返回码或业务环境。
# URL仅供显示；纯文本日志传color=0。
jobs_url_format() {
  LC_ALL=en_US.UTF-8 /usr/bin/awk -v color="${1:-0}" -v lines="${2:-1}" '
    # URL 范围只在展示文本上识别；不会改写真实请求或输出数据。
    function urlInit() {
      urlPattern = "[A-Za-z][A-Za-z0-9+.-]*://[^[:space:]<>\"" sprintf("%c", 39) esc "]+"
      urlPunctuationCount = split("，|。|；|：|！|？|、|（|）|【|】|《|》|「|」|『|』|“|”|‘|’", urlPunctuation, "\\|")
    }
    function urlCount(value, token, total, idx) {
      total = 0
      for (idx = 1; idx <= length(value); idx++) if (substr(value, idx, 1) == token) total++
      return total
    }
    function urlTrim(value, idx, at, last) {
      for (idx = 1; idx <= urlPunctuationCount; idx++) {
        at = index(value, urlPunctuation[idx])
        if (at) value = substr(value, 1, at - 1)
      }
      while (length(value)) {
        last = substr(value, length(value), 1)
        if (index(".,;:!?", last) > 0 || (last == ")" && urlCount(value, ")") > urlCount(value, "(")) ||
            (last == "]" && urlCount(value, "]") > urlCount(value, "[")) || (last == "}" && urlCount(value, "}") > urlCount(value, "{"))) {
          value = substr(value, 1, length(value) - 1)
        } else break
      }
      return value
    }
    function urlClean(value, preserve, output, token, start, size) {
      gsub(esc "\\][^" esc sprintf("%c", 7) "]*(" sprintf("%c", 7) "|" esc "\\\\)", "", value)
      output = ""
      while (match(value, esc "\\[[0-?]*[ -/]*[@-~]")) {
        start = RSTART; size = RLENGTH; token = substr(value, start, size)
        output = output substr(value, 1, start - 1)
        if (preserve && token ~ /m$/) output = output token
        value = substr(value, start + size)
      }
      return output value
    }
    # 题干分段前临时遮蔽地址，地址里的 Enter、/、?、= 不参与选项识别。
    function urlProtect(value, output, at, size, token, marker, number, original) {
      urlProtectedCount = 0; output = ""; original = value; number = 0
      while (match(value, urlPattern)) {
        at = RSTART; size = RLENGTH; token = urlTrim(substr(value, at, size))
        do { marker = sprintf("%c", 2) "U" ++number sprintf("%c", 3) } while (index(original, marker))
        urlProtected[++urlProtectedCount] = token; urlMarkers[urlProtectedCount] = marker
        output = output substr(value, 1, at - 1) marker
        value = substr(value, at + length(token))
      }
      return output value
    }
    function urlRestore(value, idx, token, at) {
      for (idx = urlProtectedCount; idx > 0; idx--) {
        token = urlMarkers[idx]
        while ((at = index(value, token))) value = substr(value, 1, at - 1) urlProtected[idx] substr(value, at + length(token))
      }
      return value
    }
    # 保存原 SGR 的有效序列；RGB 中的零值不能误认为整体复位。
    function urlTrack(tokens, token, code, idx, total, reset, fields) {
      while (match(tokens, esc "\\[[0-9;:]*m")) {
        token = substr(tokens, RSTART, RLENGTH)
        tokens = substr(tokens, RSTART + RLENGTH)
        code = substr(token, 3, length(token) - 3); reset = (code == "")
        total = split(code, fields, ";")
        for (idx = 1; idx <= total; idx++) {
          if (fields[idx] == "0") reset = 1
          if ((fields[idx] == "38" || fields[idx] == "48" || fields[idx] == "58") && idx < total) {
            if (fields[idx + 1] == "2") idx += 4
            else if (fields[idx + 1] == "5") idx += 2
          }
        }
        if (reset) urlActive = ""
        urlActive = urlActive token
      }
    }
    # 用可见字符位置映射原 SGR，URL 内已有样式也会重新覆为绿下划线。
    function urlRender(value, output, visible, rest, key, at, size, token, idx, offset, url, inURL) {
      value = urlClean(value, color)
      if (!color) return value
      for (key in urlStyles) delete urlStyles[key]
      for (key in urlStarts) delete urlStarts[key]
      for (key in urlEnds) delete urlEnds[key]
      visible = ""; rest = value
      while (match(rest, esc "\\[[0-9;:]*m")) {
        at = RSTART; size = RLENGTH; token = substr(rest, at, size)
        visible = visible substr(rest, 1, at - 1)
        urlStyles[length(visible) + 1] = urlStyles[length(visible) + 1] token
        rest = substr(rest, at + size)
      }
      visible = visible rest; rest = visible; offset = 0
      while (match(rest, urlPattern)) {
        at = RSTART; size = RLENGTH; url = urlTrim(substr(rest, at, size))
        urlStarts[offset + at] = 1; urlEnds[offset + at + length(url) - 1] = 1
        offset += at + length(url) - 1; rest = substr(visible, offset + 1)
      }
      output = ""; inURL = 0
      for (idx = 1; idx <= length(visible) + 1; idx++) {
        if (idx in urlStyles) {
          token = urlStyles[idx]; output = output token; urlTrack(token)
          if (inURL) output = output esc "[32;4m"
        }
        if (idx > length(visible)) break
        if (idx in urlStarts) { output = output esc "[32;4m"; inURL = 1 }
        output = output substr(visible, idx, 1)
        if (idx in urlEnds) { output = output esc "[0m" urlActive; inURL = 0 }
      }
      return output
    }
    BEGIN { esc = sprintf("%c", 27); first = 1; urlInit() }
    {
      if (lines == 2) {
        if (!first) printf "%s\n", urlRender(pending)
        pending = $0; first = 0
      } else {
        if (!lines && !first) printf "\n"
        printf "%s", urlRender($0)
        if (lines) printf "\n"
        first = 0
      }
    }
    END {
      if (lines == 2 && !first) {
        sub(sprintf("%c", 1) "$", "", pending)
        printf "%s", urlRender(pending)
      }
    }
  '
}
# URL仅供显示；纯文本日志传color=0。
jobs_url_stream() {
  local url_color=0
  if [ -t 1 ] && jobs_prompt_color_ready; then url_color=1; fi
  jobs_url_format "$url_color" "${1:-1}"
}
jobs_prompt_color_ready() {
  env | LC_ALL=C /usr/bin/grep -iE '^(SOURCETREE|SOURCE_TREE)' >/dev/null && return 1
  [ -z "${NO_COLOR+x}" ] && [ -n "${TERM:-}" ] && [ "${TERM:-}" != dumb ] &&
    [ "${PLAIN_OUTPUT:-0}" != 1 ] && [ "${IS_SOURCETREE_RUNTIME:-0}" != 1 ]
}
# 使用原生 awk 按实际输出类型显示提示与普通文本。
jobs_prompt_format() {
  # 中文字符类按UTF-8字符处理，仅约束此awk进程，保留调用者locale。
  LC_ALL=en_US.UTF-8 /usr/bin/awk -v color="${1:-0}" -v lines="${2:-0}" -v question="${3:-0}" '
    # URL 范围只在展示文本上识别；不会改写真实请求或输出数据。
    function urlInit() {
      urlPattern = "[A-Za-z][A-Za-z0-9+.-]*://[^[:space:]<>\"" sprintf("%c", 39) esc "]+"
      urlPunctuationCount = split("，|。|；|：|！|？|、|（|）|【|】|《|》|「|」|『|』|“|”|‘|’", urlPunctuation, "\\|")
    }
    function urlCount(value, token, total, idx) {
      total = 0
      for (idx = 1; idx <= length(value); idx++) if (substr(value, idx, 1) == token) total++
      return total
    }
    function urlTrim(value, idx, at, last) {
      for (idx = 1; idx <= urlPunctuationCount; idx++) {
        at = index(value, urlPunctuation[idx])
        if (at) value = substr(value, 1, at - 1)
      }
      while (length(value)) {
        last = substr(value, length(value), 1)
        if (index(".,;:!?", last) > 0 || (last == ")" && urlCount(value, ")") > urlCount(value, "(")) ||
            (last == "]" && urlCount(value, "]") > urlCount(value, "[")) || (last == "}" && urlCount(value, "}") > urlCount(value, "{"))) {
          value = substr(value, 1, length(value) - 1)
        } else break
      }
      return value
    }
    function urlClean(value, preserve, output, token, start, size) {
      gsub(esc "\\][^" esc sprintf("%c", 7) "]*(" sprintf("%c", 7) "|" esc "\\\\)", "", value)
      output = ""
      while (match(value, esc "\\[[0-?]*[ -/]*[@-~]")) {
        start = RSTART; size = RLENGTH; token = substr(value, start, size)
        output = output substr(value, 1, start - 1)
        if (preserve && token ~ /m$/) output = output token
        value = substr(value, start + size)
      }
      return output value
    }
    # 保存原 SGR 的有效序列；RGB 中的零值不能误认为整体复位。
    function urlTrack(tokens, token, code, idx, total, reset, fields) {
      while (match(tokens, esc "\\[[0-9;:]*m")) {
        token = substr(tokens, RSTART, RLENGTH)
        tokens = substr(tokens, RSTART + RLENGTH)
        code = substr(token, 3, length(token) - 3); reset = (code == "")
        total = split(code, fields, ";")
        for (idx = 1; idx <= total; idx++) {
          if (fields[idx] == "0") reset = 1
          if ((fields[idx] == "38" || fields[idx] == "48" || fields[idx] == "58") && idx < total) {
            if (fields[idx + 1] == "2") idx += 4
            else if (fields[idx + 1] == "5") idx += 2
          }
        }
        if (reset) urlActive = ""
        urlActive = urlActive token
      }
    }
    # 用可见字符位置映射原 SGR，URL 内已有样式也会重新覆为绿下划线。
    function urlRender(value, output, visible, rest, key, at, size, token, idx, offset, url, inURL) {
      value = urlClean(value, color)
      if (!color) return value
      for (key in urlStyles) delete urlStyles[key]
      for (key in urlStarts) delete urlStarts[key]
      for (key in urlEnds) delete urlEnds[key]
      visible = ""; rest = value
      while (match(rest, esc "\\[[0-9;:]*m")) {
        at = RSTART; size = RLENGTH; token = substr(rest, at, size)
        visible = visible substr(rest, 1, at - 1)
        urlStyles[length(visible) + 1] = urlStyles[length(visible) + 1] token
        rest = substr(rest, at + size)
      }
      visible = visible rest; rest = visible; offset = 0
      while (match(rest, urlPattern)) {
        at = RSTART; size = RLENGTH; url = urlTrim(substr(rest, at, size))
        urlStarts[offset + at] = 1; urlEnds[offset + at + length(url) - 1] = 1
        offset += at + length(url) - 1; rest = substr(visible, offset + 1)
      }
      output = ""; inURL = 0
      for (idx = 1; idx <= length(visible) + 1; idx++) {
        if (idx in urlStyles) {
          token = urlStyles[idx]; output = output token; urlTrack(token)
          if (inURL) output = output esc "[32;4m"
        }
        if (idx > length(visible)) break
        if (idx in urlStarts) { output = output esc "[32;4m"; inURL = 1 }
        output = output substr(visible, idx, 1)
        if (idx in urlEnds) { output = output esc "[0m" urlActive; inURL = 0 }
      }
      return output
    }
    # 明确等待输入的提示覆盖原样式，普通输出保留原样式和 URL 高亮。
    function render(value) {
      if (!question) return urlRender(value)
      value = urlClean(value, 0)
      return color && value != "" ? esc "[1;31m" value esc "[0m" : value
    }
    BEGIN { esc = sprintf("%c", 27); first = 1; urlInit() }
    {
      if (lines == 2) {
        if (!first) printf "%s\n", render(pending)
        pending = $0
        first = 0
        next
      }
      if (!lines && !first) printf "\n"
      printf "%s", render($0)
      if (lines) printf "\n"
      first = 0
    }
    END {
      if (lines == 2 && !first) {
        sub(sprintf("%c", 1) "$", "", pending)
        printf "%s", render(pending)
      }
    }
  '
}
# read 的命令替换会使 stdout 成为管道，按输入与提示所在 stderr 判断终端。
jobs_prompt_render() {
  local jobs_prompt_color=0
  if [ -t 0 ] && [ -t 2 ] && jobs_prompt_color_ready; then jobs_prompt_color=1; fi
  printf "%s" "$1" | jobs_prompt_format "$jobs_prompt_color" 0 1
}
# 仅放在显示链末端；tee 在此函数之前接收纯文本，不把 ANSI 写入日志。
jobs_prompt_stream() {
  local jobs_prompt_color=0
  if [ -t 1 ] && jobs_prompt_color_ready; then jobs_prompt_color=1; fi
  jobs_prompt_format "$jobs_prompt_color" 1
}
# 显示管道保留原末尾换行；只删除本轮追加的最后一个结束标记。
jobs_prompt_filter() {
  local jobs_prompt_color=0 jobs_prompt_question=0
  case "${1:-0}" in 1|2|--question) jobs_prompt_question=1 ;; esac
  if [ "${1:-0}" != 2 ] && [ -t 1 ] && jobs_prompt_color_ready; then jobs_prompt_color=1; fi
  { /bin/cat; printf '\001'; } | jobs_prompt_format "$jobs_prompt_color" 2 "$jobs_prompt_question"
}
# 仅包装原 printf/echo/print 展示，原参数、尾换行与显示命令退出码保持不变。
jobs_prompt_output() {
  local jobs_prompt_status=0 jobs_prompt_stderr=0 jobs_prompt_arg="" jobs_prompt_previous="" jobs_prompt_question=0
  if [ "${1:-}" = --question ]; then
    jobs_prompt_question=1
    if [ ! -t 0 ]; then jobs_prompt_question=2; fi
    shift
  fi
  if [ "${1:-}" = print ]; then
    for jobs_prompt_arg in "$@"; do
      case "$jobs_prompt_arg" in -?*u2*|-u2) jobs_prompt_stderr=1 ;; esac
      if [ "$jobs_prompt_previous" = -u ] && [ "$jobs_prompt_arg" = 2 ]; then jobs_prompt_stderr=1; fi
      jobs_prompt_previous="$jobs_prompt_arg"
      [ "$jobs_prompt_arg" != -- ] || break
    done
  fi
  if [ -n "${ZSH_VERSION:-}" ]; then
    if [ "$jobs_prompt_stderr" = 1 ]; then
      "$@" 2>&1 | jobs_prompt_filter "$jobs_prompt_question" >&2
      jobs_prompt_status=$(( ${pipestatus[1]} != 0 ? ${pipestatus[1]} : ${pipestatus[2]} ))
    else
      "$@" | jobs_prompt_filter "$jobs_prompt_question"
      jobs_prompt_status=$(( ${pipestatus[1]} != 0 ? ${pipestatus[1]} : ${pipestatus[2]} ))
    fi
  elif [ -n "${BASH_VERSION:-}" ]; then
    "$@" | jobs_prompt_filter "$jobs_prompt_question"
    jobs_prompt_status=$(( ${PIPESTATUS[0]} != 0 ? ${PIPESTATUS[0]} : ${PIPESTATUS[1]} ))
  else
    "$@" | jobs_prompt_filter "$jobs_prompt_question"
    jobs_prompt_status=$?
  fi
  return "$jobs_prompt_status"
}
# 仅替换日志 primitive 的 tee：磁盘同步追加纯文，终端保留非选项原色。
jobs_prompt_tee() {
  local jobs_prompt_log="$1" jobs_prompt_line="" jobs_prompt_newline=0
  while :; do
    jobs_prompt_line=""
    if IFS= read -r jobs_prompt_line; then jobs_prompt_newline=1; else jobs_prompt_newline=0; [ -n "$jobs_prompt_line" ] || break; fi
    if [ "$jobs_prompt_newline" = 1 ]; then
      { printf '%s\n' "$jobs_prompt_line"; printf '\001'; } | jobs_prompt_format 0 2 >> "$jobs_prompt_log" || return $?
      printf '%s\n' "$jobs_prompt_line" | jobs_prompt_filter || return $?
    else
      { printf '%s' "$jobs_prompt_line"; printf '\001'; } | jobs_prompt_format 0 2 >> "$jobs_prompt_log" || return $?
      printf '%s' "$jobs_prompt_line" | jobs_prompt_filter || return $?
    fi
  done
}
# JOBS_INPUT_CHOICE_STYLE_END

jobs_intro_style() {
  local intro_color=0
  if [ -t 1 ] && jobs_prompt_color_ready; then
    intro_color=1
  fi
  /usr/bin/awk -v color="$intro_color" -v role="${1:-body}" '
    BEGIN { esc = sprintf("%c", 27) }
    {
      gsub(esc "\\[[0-9;]*m", "")
      gsub(/\\(033|e|x1[bB])\[[0-9;]*m/, "")
      if (!color || $0 ~ /^[[:space:]]*$/) { print; next }
      numbered = ($0 ~ /^[[:space:]➤ℹ🔹✔⚠]*([0-9]+[、.)）]|[0-9]+️⃣|[-•])/)
      heading = ($0 ~ /^[[:space:]]*#{1,6}[[:space:]]/ || $0 ~ /[：:][[:space:]]*$/ || $0 ~ /^[[:space:]]*[=━─-]{3}/)
      title = (!numbered && (role == "title" || heading))
      if (role == "auto" && !seen && !numbered) title = 1
      if ($0 !~ /^[[:space:]]*[=━─-]+[[:space:]]*$/) seen = 1
      printf "%s%s%s\n", esc (title ? "[1;32m" : "[0;32m"), $0, esc "[0m"
    }
  ' | jobs_url_stream
}
# 用脚本真实路径定位配置仓。启动目录和从其它仓库继承的 Git 环境均不参与定位。
SCRIPT_PATH="${0:A}"
SCRIPT_DIR="${SCRIPT_PATH:h}"
SOURCE_ROOT="${SCRIPT_DIR:h}"
USER_DATA="$HOME/Library/Developer/Xcode/UserData"
RUNTIME="$USER_DATA/CodeSnippets"
LOG_DIR="${TMPDIR:-/tmp}"
LOG_FILE=""
LOCK_DIR=""
RECORD=""
CANDIDATE=""
RESTORE_FROM=""
SOURCE_GIT=""
SOURCE_HEAD=""
BRANCH=""
LOCKED=0

show_script_intro_and_wait() {
  local answer=""
  print -r -- '【MacOS】💉双击安装JobsCodeSnippets' | jobs_intro_style title
  if [[ "${1:-}" == --rollback ]]; then
    print -r -- "核对注入记录并恢复原目录，保留换下的副本。记录目录 ${2:-未指定}" | jobs_intro_style body
  else
    print -r -- "从配置仓读取片段、根 README、配套文件和 Git 历史。来源 $SOURCE_ROOT" | jobs_intro_style body
    print -r -- '已有安装会先备份。请停止编辑片段及 Git 操作，未发布的运行态改动会阻止覆盖。' | jobs_intro_style body
  fi
  print -r -- "目标 $RUNTIME" | jobs_intro_style body
  print -r -- "离线执行，不提交、不推送、不重启 Xcode。日志写入 ${LOG_DIR%/}/JobsCodeSnippets.XXXXXXXX.log" | jobs_intro_style body
  [[ -t 0 && -t 2 ]] || { print -u2 -r -- '需要交互终端确认，未执行。'; return 2; }
  local jobs_intro_answer=''
  while true; do
    IFS= read -r "jobs_intro_answer?$(jobs_prompt_render '按回车继续，Ctrl+C 取消：')" || return 130
    [[ -z "$jobs_intro_answer" ]] && break
  done
}

log_step() {
  print -r -- "$1" | jobs_prompt_tee "$LOG_FILE"
}

stop_install() {
  log_step "✖ $1" >&2
  exit 1
}

# 仅在本进程内限制传输协议，防止本地同步意外联网。
repo_git() {
  local repo="$1"
  shift
  command git -C "$repo" -c core.hooksPath=/dev/null -c core.fsmonitor=false \
    -c gc.auto=0 -c maintenance.auto=false -c submodule.recurse=false "$@"
}

# 第二步目录换名失败或收到中断时，优先恢复旧目录，绝不覆盖新出现的对象。
TRAPEXIT() {
  local result=$?
  (( ZSH_SUBSHELL == 0 )) || return "$result"
  if [[ -n "$RESTORE_FROM" && -d "$RESTORE_FROM" && ! -e "$RUNTIME" && ! -L "$RUNTIME" ]]; then
    /bin/mv -n "$RESTORE_FROM" "$RUNTIME" && [[ ! -d "$RESTORE_FROM" ]] || print -u2 -r -- "请从此目录恢复 $RESTORE_FROM"
  fi
  if (( LOCKED )) && [[ -d "$LOCK_DIR" && ! -L "$LOCK_DIR" && -f "$LOCK_DIR/owner" && "$(<"$LOCK_DIR/owner")" == "$$" ]]; then
    /bin/rm -f "$LOCK_DIR/owner" && /bin/rmdir "$LOCK_DIR"
  fi
  if [[ -n "$LOG_FILE" ]]; then
    print -r -- "退出码 $result，日志 $LOG_FILE" | jobs_prompt_tee "$LOG_FILE"
  fi
  return "$result"
}

initialize_runtime() {
  setopt NO_NOMATCH PIPE_FAIL
  umask 077
  unset GIT_DIR GIT_WORK_TREE GIT_COMMON_DIR GIT_INDEX_FILE GIT_OBJECT_DIRECTORY GIT_ALTERNATE_OBJECT_DIRECTORIES
  unset GIT_CONFIG GIT_CONFIG_COUNT GIT_CONFIG_PARAMETERS GIT_NAMESPACE GIT_SHALLOW_FILE GIT_PREFIX
  export GIT_OPTIONAL_LOCKS=0 GIT_ALLOW_PROTOCOL=file GIT_TERMINAL_PROMPT=0 GIT_NO_LAZY_FETCH=1
  export PATH="$PATH:/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin"
  LOG_FILE="$(mktemp "${LOG_DIR%/}/JobsCodeSnippets.XXXXXXXX")" || exit 1
  /bin/mv "$LOG_FILE" "$LOG_FILE.log" || exit 1
  LOG_FILE="$LOG_FILE.log"
  trap 'exit 130' INT
  trap 'exit 143' TERM
  trap 'exit 129' HUP
  [[ "$HOME" == /* && "$HOME" != / && -d "$HOME" ]] || stop_install '用户目录无效。'
  [[ ! -L "$RUNTIME" && "${SOURCE_ROOT:A}" != "${RUNTIME:A}" ]] || stop_install '请从配置仓启动，不能在运行态内自注入或覆盖链接。'
  [[ "$SOURCE_ROOT/" != "${RUNTIME:A}/"* && "${RUNTIME:A}/" != "$SOURCE_ROOT/"* ]] || stop_install '来源与目标目录相互嵌套。'
  command git --version >/dev/null || stop_install '请先安装 Xcode Command Line Tools。'
  /bin/mkdir -p "$USER_DATA" || stop_install '无法创建 Xcode 用户目录。'
  LOCK_DIR="$USER_DATA/.JobsCodeSnippets.lock"
  /bin/mkdir "$LOCK_DIR" 2>/dev/null || stop_install "已有操作或遗留锁，请核对 $LOCK_DIR"
  print -r -- "$$" > "$LOCK_DIR/owner" || exit 1
  LOCKED=1
}

# 切换前后按相对路径、权限、所有者和文件字节比对，目录内不接受符号链接和特殊文件。
tree_digest() (
  cd -P -- "$1" || return 1
  local scope="${2:-all}" item
  local -a entries files
  for item in ./**/*(DN); do
    if [[ "$scope" == work && ( "$item" == ./.git || "$item" == ./.git/* ) ]]; then
      continue
    fi
    [[ ! -L "$item" && ( -f "$item" || -d "$item" ) ]] || return 1
    entries+=("$item")
    [[ ! -f "$item" ]] || files+=("$item")
  done
  {
    if (( ${#entries} )); then
      printf '%s\0' "${entries[@]}" | /usr/bin/xargs -0 /usr/bin/stat -f '%p %u %g %N' || return 1
    fi
    if (( ${#files} )); then
      printf '%s\0' "${files[@]}" | /usr/bin/xargs -0 /usr/bin/shasum -a 256 || return 1
    fi
  } | /usr/bin/shasum -a 256 | /usr/bin/awk '{print $1}'
)

# 配置仓允许子模块指针，运行态必须有独立 .git 目录。
check_repo() {
  local repo="$1" root meta flag marker locks
  root="$(repo_git "$repo" rev-parse --show-toplevel)" || stop_install "不是 Git 工作树 $repo"
  meta="$(repo_git "$repo" rev-parse --absolute-git-dir)" || exit 1
  [[ "${root:A}" == "${repo:A}" && ! -L "$repo/.git" ]] || stop_install "仓库根目录不匹配 $repo"
  if [[ "$repo" != "$SOURCE_ROOT" ]]; then
    [[ -d "$repo/.git" && "${meta:A}" == "${repo:A}/.git" ]] || stop_install '运行态 Git 元数据不独立。'
    if repo_git "$repo" config --get core.worktree >/dev/null; then
      stop_install '运行态包含外部工作树绑定。'
    fi
  fi
  for marker in MERGE_HEAD CHERRY_PICK_HEAD REVERT_HEAD rebase-merge rebase-apply sequencer \
                commondir worktrees objects/info/alternates shallow info/sparse-checkout; do
    [[ ! -e "$meta/$marker" && ! -L "$meta/$marker" ]] || stop_install "不支持或未完成的 Git 状态 $marker"
  done
  locks="$(/usr/bin/find "$meta" \( -name '*.lock' -o -type l \) -print -quit)" || exit 1
  [[ -z "$locks" ]] || stop_install "Git 元数据内有锁或链接 $locks"
  flag="$(repo_git "$repo" ls-files -v --stage | /usr/bin/awk '/^[^H] / || /^H (160000|120000) / {print "unsafe"}')" || exit 1
  [[ -z "$flag" ]] || stop_install "检测到冲突、链接、子仓或特殊索引标记 $repo"
  repo_git "$repo" diff --cached --quiet --no-ext-diff HEAD -- || stop_install "请先处理已暂存的修改 $repo"
}

inspect_source() {
  check_repo "$SOURCE_ROOT"
  SOURCE_GIT="$(repo_git "$SOURCE_ROOT" rev-parse --absolute-git-dir)" || exit 1
  SOURCE_HEAD="$(repo_git "$SOURCE_ROOT" rev-parse --verify HEAD)" || exit 1
  BRANCH="$(repo_git "$SOURCE_ROOT" symbolic-ref --quiet --short HEAD)" || stop_install '请先在配置仓检出正常分支。'
  [[ -f "$SOURCE_ROOT/README.md" && ! -L "$SOURCE_ROOT/README.md" ]] || stop_install '来源缺少根 README.md。'
  repo_git "$SOURCE_ROOT" ls-files --error-unmatch -- README.md >/dev/null || stop_install '根 README.md 未被源仓跟踪。'
  log_step "配置仓 $SOURCE_ROOT  分支 $BRANCH  版本 ${SOURCE_HEAD[1,12]}"
}

# Git 的文件清单不含 .git、忽略项和其它未跟踪的私有文件。
list_source_files() {
  repo_git "$SOURCE_ROOT" ls-files --cached -z || return 1
  repo_git "$SOURCE_ROOT" ls-files --others --exclude-standard -z -- ':(top,glob)*.codesnippet'
}

copy_worktree() {
  local list="$RECORD/files" rel absolute
  local -a snippets
  list_source_files > "$list" || exit 1
  while IFS= read -r -d '' rel; do
    absolute="$SOURCE_ROOT/$rel"
    [[ -f "$absolute" && ! -L "$absolute" && "${absolute:A}" == "$absolute" ]] || stop_install "源文件缺失或路径不安全 $rel"
  done < "$list"
  /usr/bin/tar -cf - -C "$SOURCE_ROOT" --null -T "$list" | /usr/bin/tar -xpf - -C "$CANDIDATE" || stop_install '复制工作文件失败。'
  snippets=("$CANDIDATE"/*.codesnippet(N.))
  (( ${#snippets} )) || stop_install '没有可安装的根目录片段。'
  /usr/bin/plutil -lint -s -- "${snippets[@]}" || stop_install '片段格式错误，原目录保持不变。'
  log_step "已校验 ${#snippets} 个代码片段和根 README。"
}

# 只同步发布所需的仓库配置，保留运行态自己的工具设置、钩子和历史记录。
copy_git_settings() {
  local entry key value current symref target
  local -A assigned
  repo_git "$SOURCE_ROOT" config --local --no-includes --null --list |
  while IFS= read -r -d '' entry; do
    key="${entry%%$'\n'*}"
    value="${entry#*$'\n'}"
    case "$key" in
      remote.*.url|remote.*.pushurl|remote.*.fetch|remote.*.push|remote.*.jobspushbranch|\
      branch.*.remote|branch.*.merge|branch.*.pushremote|remote.pushdefault|push.default|core.quotepath|\
      filter.jobs-markdown-toc.clean|filter.jobs-markdown-toc.smudge|filter.jobs-markdown-toc.required) ;;
      *) continue ;;
    esac
    if [[ -z "${assigned[$key]-}" ]]; then
      if repo_git "$CANDIDATE" config --local --get "$key" >/dev/null; then
        if [[ "$key" == remote.*.url || "$key" == remote.*.pushurl ]]; then
          current="$(repo_git "$CANDIDATE" config --local --get-all "$key")" || exit 1
          [[ "$current" == "$(repo_git "$SOURCE_ROOT" config --local --get-all "$key")" ]] || stop_install "两边远端地址不同，请核实 $key"
        fi
        repo_git "$CANDIDATE" config --local --unset-all "$key" || exit 1
      fi
      assigned[$key]=1
    fi
    repo_git "$CANDIDATE" config --local --add "$key" "$value" || exit 1
  done || stop_install '无法同步仓库本地配置。'
  if [[ -f "$SOURCE_GIT/jobs-markdown-toc.json" ]]; then
    /bin/cp -p "$SOURCE_GIT/jobs-markdown-toc.json" "$CANDIDATE/.git/" || exit 1
  fi
  repo_git "$SOURCE_ROOT" for-each-ref --format='%(refname) %(symref)' refs/remotes/ > "$RECORD/remote-heads" || exit 1
  while read -r symref target; do
    [[ -n "$target" ]] || continue
    repo_git "$CANDIDATE" symbolic-ref "$symref" "$target" || exit 1
  done < "$RECORD/remote-heads"
}

# 旧运行态可能单独配置了 pushurl。核对实际收发地址，避免向另一仓发布。
verify_remotes() {
  local name remotes source_urls runtime_urls
  local direction
  local -a options
  remotes="$(repo_git "$SOURCE_ROOT" remote)" || exit 1
  for name in "${(@f)remotes}"; do
    [[ -n "$name" ]] || continue
    for direction in fetch push; do
      options=(--all)
      [[ "$direction" != push ]] || options+=(--push)
      source_urls="$(repo_git "$SOURCE_ROOT" remote get-url "${options[@]}" "$name")" || exit 1
      runtime_urls="$(repo_git "$CANDIDATE" remote get-url "${options[@]}" "$name")" || exit 1
      [[ "$source_urls" == "$runtime_urls" ]] || stop_install "远端 $name 的拉取或推送地址不一致，已停止。"
    done
  done
}

# 只在未发布的副本中接收本机对象。无强制 refspec，已有分支必须能快进。
prepare_git() {
  local old_head="" old_branch="" changes=""
  if [[ -e "$RUNTIME/.git" ]]; then
    check_repo "$RUNTIME"
    old_branch="$(repo_git "$RUNTIME" symbolic-ref -q --short HEAD)" || stop_install '运行态处于游离状态。'
    [[ "$old_branch" == "$BRANCH" ]] || stop_install '两边当前分支不同，已停止。'
    old_head="$(repo_git "$RUNTIME" rev-parse HEAD)" || exit 1
    changes="$(repo_git "$RUNTIME" status --porcelain=v1 --untracked-files=all --ignored=matching)" || stop_install '读取运行态状态失败。'
    if [[ -n "$changes" ]]; then
      [[ "$old_head" == "$SOURCE_HEAD" && "$(tree_digest "$RUNTIME" work)" == "$(tree_digest "$CANDIDATE" work)" ]] ||
        stop_install '运行态有本地改动或额外文件，请先保存并从运行态发布。'
    fi
    /bin/cp -pR "$RUNTIME/.git" "$CANDIDATE/.git" || stop_install '无法复制运行态 Git 数据。'
  else
    repo_git "$CANDIDATE" init --quiet --initial-branch="$BRANCH" || stop_install '创建独立 Git 仓库失败。'
  fi

  repo_git "$CANDIDATE" fetch --quiet --atomic --no-tags --no-write-fetch-head --no-recurse-submodules \
    --update-head-ok -- "$SOURCE_ROOT" 'refs/heads/*:refs/heads/*' 'refs/tags/*:refs/tags/*' 'refs/remotes/*:refs/remotes/*' ||
    stop_install '无法快进本地 Git 引用。请检查独有提交、标签或分支分叉，原目录未替换。'
  if [[ -n "$old_head" ]]; then
    repo_git "$CANDIDATE" merge-base --is-ancestor "$old_head" "$SOURCE_HEAD" || stop_install '运行态有配置仓尚未拉取的提交。'
  fi
  copy_git_settings
  verify_remotes
  repo_git "$CANDIDATE" read-tree HEAD || stop_install '候选索引初始化失败。'
  check_repo "$CANDIDATE"
  [[ "$(repo_git "$CANDIDATE" rev-parse HEAD)" == "$SOURCE_HEAD" ]] || stop_install '候选版本不匹配。'
  repo_git "$CANDIDATE" fsck --no-progress --connectivity-only --no-dangling >/dev/null || stop_install 'Git 对象不完整。'
  repo_git "$CANDIDATE" status --porcelain >/dev/null || stop_install '请检查目录过滤器和 Node 入口。'
}

# 不在运行态已被用户改动时回滚。换名前后的完整目录均保留。
rollback_install() {
  local record="$1" expected current
  [[ "$record" == /* && -d "$record" && -O "$record" && ! -L "$record" &&
     "${record:A:h}" == "${USER_DATA:A}" && "${record:t}" == .JobsCodeSnippets.???????? &&
     -f "$record/after" && -f "$record/before" && ! -e "$record/rolled-back" ]] || stop_install '记录目录无效或已恢复。'
  [[ -d "$RUNTIME" ]] || stop_install '当前运行目录已不存在。'
  current="$(tree_digest "$RUNTIME")" || stop_install '无法核对当前目录。'
  [[ -n "$current" && "$current" == "$(<"$record/after")" ]] || stop_install '注入后运行态内容或 Git 数据已变，保留现状。'
  expected="$(<"$record/before")"
  if [[ "$expected" != absent ]]; then
    [[ -d "$record/previous" && ! -L "$record/previous" && -n "$expected" &&
       "$(tree_digest "$record/previous")" == "$expected" ]] || stop_install '原备份缺失或已变化。'
  fi
  [[ ! -L "$record/rolled-back" ]] || stop_install '恢复路径是链接，已停止。'
  RESTORE_FROM="$record/rolled-back"
  /bin/mv -n "$RUNTIME" "$RESTORE_FROM" || stop_install '移动当前目录失败。'
  [[ ! -e "$RUNTIME" && ! -L "$RUNTIME" ]] || stop_install '目标被其它进程占用。'
  [[ "$(tree_digest "$RESTORE_FROM")" == "$current" ]] || stop_install '恢复期间运行态出现新改动，已停止。'
  if [[ "$expected" != absent ]]; then
    /bin/mv -n "$record/previous" "$RUNTIME" && [[ ! -e "$record/previous" ]] || stop_install '恢复原备份失败。'
  fi
  RESTORE_FROM=""
  log_step "已恢复注入前状态，换下的目录保留在 $record/rolled-back"
}

verify_inputs() {
  local rel original="$1"
  [[ "$(repo_git "$SOURCE_ROOT" rev-parse HEAD)" == "$SOURCE_HEAD" &&
     "$(repo_git "$SOURCE_ROOT" symbolic-ref -q --short HEAD)" == "$BRANCH" ]] || stop_install '复制期间源仓分支发生变化。'
  list_source_files | /usr/bin/cmp -s - "$RECORD/files" || stop_install '复制期间源仓清单发生变化。'
  while IFS= read -r -d '' rel; do
    /usr/bin/cmp -s "$SOURCE_ROOT/$rel" "$CANDIDATE/$rel" || stop_install "文件已变化 $rel"
  done < "$RECORD/files"
  if [[ "$original" == absent ]]; then
    [[ ! -e "$RUNTIME" && ! -L "$RUNTIME" ]] || stop_install '目标目录已出现。'
  else
    [[ -d "$RUNTIME" && ! -L "$RUNTIME" && "$(tree_digest "$RUNTIME")" == "$original" ]] ||
      stop_install '注入期间运行态发生变化，没有覆盖。'
  fi
}

install_snippets() {
  local before=absent after="" extra=""
  inspect_source
  if [[ -e "$RUNTIME" ]]; then
    [[ -d "$RUNTIME" ]] || stop_install '目标不是普通目录。'
    if [[ ! -d "$RUNTIME/.git" ]]; then
      extra="$(/usr/bin/find "$RUNTIME" -mindepth 1 -print -quit)" || exit 1
      [[ -z "$extra" ]] || stop_install '目标是已有的非独立仓库或非空目录，请先核对其内容。'
    fi
    before="$(tree_digest "$RUNTIME")" || stop_install '目标存在链接、特殊文件或无法读取。'
  fi
  RECORD="$(mktemp -d "$USER_DATA/.JobsCodeSnippets.XXXXXXXX")" || exit 1
  CANDIDATE="$RECORD/candidate"
  log_step "本次记录 $RECORD"
  /bin/mkdir "$CANDIDATE" || exit 1
  copy_worktree
  prepare_git
  after="$(tree_digest "$CANDIDATE")" || stop_install '无法核对候选目录。'
  [[ -n "$after" && -n "$before" ]] || stop_install '校验值为空。'
  verify_inputs "$before"
  print -r -- "$before" > "$RECORD/before" || exit 1
  print -r -- "$after" > "$RECORD/after" || exit 1
  if [[ "$before" != absent ]]; then
    RESTORE_FROM="$RECORD/previous"
    /bin/mv -n "$RUNTIME" "$RESTORE_FROM" || stop_install '备份运行态失败。'
    [[ "$(tree_digest "$RESTORE_FROM")" == "$before" ]] || stop_install '备份时发现并发修改，停止替换。'
  fi
  [[ ! -e "$RUNTIME" && ! -L "$RUNTIME" ]] || stop_install '目标已被其它进程占用。'
  /bin/mv -n "$CANDIDATE" "$RUNTIME" && [[ ! -e "$CANDIDATE" ]] || stop_install '发布失败，尝试恢复原目录。'
  RESTORE_FROM=""
  log_step "✔ 注入完成。请仅在 $RUNTIME 提交并推送，配置仓只拉取。"
  log_step "需要恢复时，在配置仓执行 ${(q)SCRIPT_PATH} --rollback ${(q)RECORD}"
}

main() {
  show_script_intro_and_wait "$@" || return $?
  initialize_runtime
  if (( $# == 0 )); then
    install_snippets
  elif (( $# == 2 )) && [[ "$1" == --rollback ]]; then
    rollback_install "$2"
  else
    stop_install '双击直接注入，恢复时仅使用 --rollback 和本次记录目录。'
  fi
}

main "$@"
