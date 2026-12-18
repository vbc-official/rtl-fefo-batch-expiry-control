#!/usr/bin/env bash
set -euo pipefail

SKILL_ID="205"
SKILL_SLUG="rtl-fefo-batch-expiry-control"
REPO_URL="https://github.com/vbc-official/rtl-fefo-batch-expiry-control.git"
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
  printf '  - %s: %s\n' "Danh mục SKU quản lý theo Lô/Date" "Danh sách sản phẩm có hạn sử dụng, tổng vòng đời sản phẩm (Shelf Life - SL) từ NSX đến HSD."
  printf '  - %s: %s\n' "Chính sách tuổi đời tối thiểu" "Quy định % hạn sử dụng tối thiểu còn lại khi nhập kho (ví dụ >= 70% SL) và khi xuất bán cho khách (>= 50% SL)."
  printf '  - %s: %s\n' "Phần mềm WMS/POS hỗ trợ Lot/EXP" "Khả năng nhập trường Số lô (Batch) và Ngày hết hạn (EXP) khi tạo phiếu nhập và gợi ý vị trí khi xuất."
  printf '  - %s: %s\n' "Khu vực cách ly hàng cận date" "Kệ/ô riêng biệt dành cho hàng sắp hết hạn (Near-expiry) và hàng đã hết hạn chờ hủy (Expired Quarantine)."
}

show_checklist() {
  printf 'Verification checklist for %s:\n' "${SKILL_SLUG}"
  printf '%s\n' "1. [ ] Quy trình SOP kiểm soát nhập - lưu trữ - xuất kho theo FEFO/FIFO."
  printf '%s\n' "2. [ ] Bảng quy định ngưỡng %RSL nhập kho, xuất bán và xả hàng cho từng nhóm sản phẩm."
  printf '%s\n' "3. [ ] Mẫu báo cáo cảnh báo hàng cận date theo tuần (mốc 90 - 60 - 30 ngày)."
  printf '%s\n' "4. [ ] Biểu mẫu Biên bản cách ly và tiêu hủy hàng quá hạn phục vụ kế toán thuế."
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
