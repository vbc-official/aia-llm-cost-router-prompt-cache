#!/usr/bin/env bash
set -euo pipefail

SKILL_ID="460"
SKILL_SLUG="aia-llm-cost-router-prompt-cache"
REPO_URL="https://github.com/vbc-official/aia-llm-cost-router-prompt-cache.git"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

show_help() {
  cat <<EOF
Usage: bash scripts/quickstart.sh [--info | --inputs | --checklist | --template FILE | --validate FILE | --install DIR]
Skill: [${SKILL_ID}] ${SKILL_SLUG}
EOF
}

show_info() {
  printf 'Skill ID: %s\n' "${SKILL_ID}"
  printf 'Slug:     %s\n' "${SKILL_SLUG}"
  printf 'Repo:     %s\n' "${REPO_URL}"
}

show_inputs() {
  printf 'Required inputs for %s:\n' "${SKILL_SLUG}"
  printf '  - %s: %s\n' "Nhật ký sử dụng LLM hiện tại" "Thống kê số request/ngày, số input/output token trung bình, mô hình đang dùng và chi phí theo từng tính năng."
  printf '  - %s: %s\n' "Danh mục tác vụ & Yêu cầu độ trễ" "Phân loại tác vụ: Real-time chat (< 2s) vs Xử lý nền (Batch 24h), tác vụ đơn giản vs suy luận phức tạp."
  printf '  - %s: %s\n' "Bộ dữ liệu kiểm chuẩn chất lượng" "30-50 mẫu đầu vào/đầu ra chuẩn để đảm bảo việc chuyển sang mô hình nhỏ hơn không làm tụt chất lượng."
  printf '  - %s: %s\n' "Ngân sách mục tiêu & Ngưỡng cảnh báo" "Chi phí tối đa cho phép theo ngày/tháng và mức giảm chi phí kỳ vọng."
}

show_checklist() {
  printf 'Verification checklist for %s:\n' "${SKILL_SLUG}"
  printf '%s\n' "1. [ ] Bảng kiểm toán chi phí Token hiện tại theo từng tính năng và phân tầng Tier 1/2/3."
  printf '%s\n' "2. [ ] Kiến trúc Model Router & Fallback Cascade kèm cấu hình ngưỡng chuyển mô hình."
  printf '%s\n' "3. [ ] Template Prompt đã tái cấu trúc chuẩn Prefix Caching và báo cáo Cache Hit Rate."
  printf '%s\n' "4. [ ] Hệ thống giới hạn ngân sách (Quota/Rate Limit) và kết quả so sánh chất lượng trước/sau tối ưu."
}

MODE="${1:---info}"
case "${MODE}" in
  --help|-h) show_help ;;
  --info) show_info ;;
  --inputs) show_inputs ;;
  --checklist) show_checklist ;;
  --template)
    OUT_FILE="${2:-input-template.json}"
    if command -v python >/dev/null 2>&1; then python "${SCRIPT_DIR}/run_skill.py" --template "${OUT_FILE}"; else node "${SCRIPT_DIR}/validate_skill.js" --template "${OUT_FILE}"; fi
    ;;
  --validate)
    IN_FILE="${2:?Missing input JSON file path}"
    if command -v python >/dev/null 2>&1; then python "${SCRIPT_DIR}/run_skill.py" --validate "${IN_FILE}"; else node "${SCRIPT_DIR}/validate_skill.js" --validate "${IN_FILE}"; fi
    ;;
  --install)
    TARGET_DIR="${2:-.agents/skills/${SKILL_SLUG}}"
    git clone "${REPO_URL}" "${TARGET_DIR}"
    ;;
  *)
    show_help
    exit 1
    ;;
esac
