#!/usr/bin/env python3
"""Python runner and input validator for rtl-fefo-batch-expiry-control."""

import argparse
import json
import sys
from pathlib import Path
from typing import Any, Dict, List

SKILL_SPEC: Dict[str, Any] = json.loads(r"""{
  "id": "205",
  "slug": "rtl-fefo-batch-expiry-control",
  "title": "Kiểm soát lô sản xuất, hạn sử dụng theo nguyên tắc FEFO/FIFO",
  "description": "Thiết lập quy trình quản lý mã lô (Batch/Lot) và hạn sử dụng (EXP) theo nguyên tắc FEFO (Hết hạn trước xuất trước) hoặc FIFO (Nhập trước xuất trước), giúp giảm tỷ lệ hàng cận date và hủy hàng quá hạn.",
  "category": "Bán lẻ, POS, Kho vận & Chuỗi cung ứng",
  "language": "vi",
  "nd30Compliant": false,
  "inputsRequired": [
    {
      "field": "Danh mục SKU quản lý theo Lô/Date",
      "detail": "Danh sách sản phẩm có hạn sử dụng, tổng vòng đời sản phẩm (Shelf Life - SL) từ NSX đến HSD."
    },
    {
      "field": "Chính sách tuổi đời tối thiểu",
      "detail": "Quy định % hạn sử dụng tối thiểu còn lại khi nhập kho (ví dụ >= 70% SL) và khi xuất bán cho khách (>= 50% SL)."
    },
    {
      "field": "Phần mềm WMS/POS hỗ trợ Lot/EXP",
      "detail": "Khả năng nhập trường Số lô (Batch) và Ngày hết hạn (EXP) khi tạo phiếu nhập và gợi ý vị trí khi xuất."
    },
    {
      "field": "Khu vực cách ly hàng cận date",
      "detail": "Kệ/ô riêng biệt dành cho hàng sắp hết hạn (Near-expiry) và hàng đã hết hạn chờ hủy (Expired Quarantine)."
    }
  ],
  "workflowSteps": [
    {
      "stepTitle": "Kiểm soát hạn sử dụng ngay tại cổng nhập kho (Inbound QC)",
      "actions": [
        "Đo kiểm ngày sản xuất (NSX) và hạn sử dụng (HSD) của từng lô hàng khi nhận từ NCC; từ chối nhập nếu tuổi đời còn lại thấp hơn ngưỡng quy định (thường < 70%).",
        "Ghi nhận chính xác Mã lô (Batch/Lot) và HSD lên phần mềm; không gộp chung 2 lô khác hạn sử dụng vào cùng một mã lô trên hệ thống."
      ]
    },
    {
      "stepTitle": "Sắp xếp lưu trữ và dán nhãn nhận diện trực quan (Put-away)",
      "actions": [
        "Dán nhãn màu phân biệt theo tháng/quý hết hạn lên thùng carton (Color Coding) để nhân viên dễ nhận biết bằng mắt thường.",
        "Sắp xếp hàng mới nhập (date xa) vào phía sau hoặc tầng trên, đẩy hàng date gần ra phía trước hoặc tầng lấy hàng (Pick face)."
      ]
    },
    {
      "stepTitle": "Thực thi xuất kho theo quy tắc FEFO/FIFO",
      "actions": [
        "Cấu hình phần mềm POS/WMS bắt buộc gợi ý xuất từ vị trí/lô có HSD gần nhất (FEFO) hoặc ngày nhập cũ nhất (FIFO).",
        "Yêu cầu nhân viên soạn hàng quét mã vạch lô/vị trí để hệ thống xác nhận đúng lô cần xuất, chặn xuất nhầm lô mới."
      ]
    },
    {
      "stepTitle": "Cảnh báo sớm hàng cận date (Near-expiry Alert)",
      "actions": [
        "Thiết lập báo cáo cảnh báo tự động theo các mốc (ví dụ: còn 90 ngày, 60 ngày, 30 ngày trước HSD).",
        "Chuyển thông tin danh sách hàng cận date sang bộ phận Marketing/Bán hàng để chạy chương trình giảm giá, tặng kèm hoặc combo xả hàng kịp thời."
      ]
    },
    {
      "stepTitle": "Cách ly và tiêu hủy hàng quá hạn đúng quy định",
      "actions": [
        "Ngay khi hàng chạm ngưỡng ngừng bán (ví dụ còn < 15-30 ngày tùy ngành) hoặc hết hạn, chuyển ngay sang khu vực cách ly (Quarantine), khóa xuất bán trên hệ thống.",
        "Lập Hội đồng kiểm kê, Biên bản tiêu hủy hàng hết hạn kèm hình ảnh/hóa đơn dịch vụ tiêu hủy để làm căn cứ hạch toán chi phí hợp lệ."
      ]
    }
  ],
  "rules": [
    "Tỷ lệ tuổi đời sản phẩm còn lại (% Remaining Shelf Life): %RSL = ((HSD - Ngày hiện tại) / (HSD - NSX)) * 100%.",
    "Quy tắc 3 ngưỡng FEFO chuẩn: Nhập kho yêu cầu %RSL >= 70%; Xuất bán kênh hiện đại/TMĐT yêu cầu %RSL >= 50%; Dưới 30% kích hoạt cảnh báo xả hàng; 0% (hoặc dưới ngưỡng an toàn) bắt buộc khóa bán và hủy.",
    "Nguyên tắc lưu trữ: Một vị trí (Bin) chỉ chứa một SKU thuộc một Lô/HSD duy nhất tại một thời điểm (Single Lot per Bin) nếu không có vách ngăn rõ ràng."
  ],
  "pitfalls": [
    "Cho phép nhập chung nhiều lô có hạn sử dụng khác nhau vào một mã SKU không tách Lot dẫn đến hệ thống không thể điều phối FEFO.",
    "Nhân viên lấy hàng mới ở thùng ngoài cùng cho tiện tay thay vì lấy hàng cũ bên trong, tạo ra 'hàng chết' ở đáy kệ.",
    "Bán hàng cận date cho khách hàng TMĐT mà không thông báo trước gây đánh giá 1 sao, hoàn hàng và mất uy tín thương hiệu."
  ],
  "checklist": [
    "Quy trình SOP kiểm soát nhập - lưu trữ - xuất kho theo FEFO/FIFO.",
    "Bảng quy định ngưỡng %RSL nhập kho, xuất bán và xả hàng cho từng nhóm sản phẩm.",
    "Mẫu báo cáo cảnh báo hàng cận date theo tuần (mốc 90 - 60 - 30 ngày).",
    "Biểu mẫu Biên bản cách ly và tiêu hủy hàng quá hạn phục vụ kế toán thuế."
  ]
}""")


def build_template() -> Dict[str, str]:
    """Create starter JSON keyed by every required field."""
    return {item["field"]: "" for item in SKILL_SPEC["inputsRequired"]}


def validate_payload(payload: Dict[str, Any]) -> Dict[str, Any]:
    """Validate input JSON against required fields."""
    missing: List[str] = []
    present: List[str] = []
    for item in SKILL_SPEC["inputsRequired"]:
        field = item["field"]
        val = payload.get(field)
        if val is None or (isinstance(val, str) and not val.strip()):
            missing.append(field)
        else:
            present.append(field)
    total = len(SKILL_SPEC["inputsRequired"])
    score = round((len(present) / total) * 100, 1) if total else 100.0
    return {
        "skill": SKILL_SPEC["slug"],
        "ready": len(missing) == 0,
        "readinessPercent": score,
        "presentFields": present,
        "missingFields": missing,
    }


def render_runbook(payload: Dict[str, Any]) -> str:
    """Render structured Markdown runbook from supplied inputs."""
    lines = [
        f"# Runbook: [{SKILL_SPEC['id']}] {SKILL_SPEC['title']}",
        f"- Category: {SKILL_SPEC['category']}",
        "",
        "## Provided Inputs",
    ]
    for item in SKILL_SPEC["inputsRequired"]:
        field = item["field"]
        lines.append(f"- **{field}**: {payload.get(field, '<missing>')}")
    lines.append("")
    lines.append("## Workflow Steps")
    for idx, step in enumerate(SKILL_SPEC["workflowSteps"], start=1):
        lines.append(f"{idx}. **{step['stepTitle']}**")
        for act in step["actions"]:
            lines.append(f"   - {act}")
    lines.append("")
    lines.append("## Checklist")
    for chk in SKILL_SPEC["checklist"]:
        lines.append(f"- [ ] {chk}")
    return "\n".join(lines)


def main() -> int:
    parser = argparse.ArgumentParser(description=f"Runner for {SKILL_SPEC['slug']}")
    parser.add_argument("--info", action="store_true")
    parser.add_argument("--checklist", action="store_true")
    parser.add_argument("--template", metavar="FILE")
    parser.add_argument("--validate", metavar="FILE")
    parser.add_argument("--runbook", metavar="FILE")
    args = parser.parse_args()

    if args.template:
        out_path = Path(args.template)
        out_path.write_text(json.dumps(build_template(), indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
        print(f"Wrote starter input template to {out_path}")
        return 0
    if args.validate:
        data = json.loads(Path(args.validate).read_text(encoding="utf-8"))
        report = validate_payload(data)
        print(json.dumps(report, indent=2, ensure_ascii=False))
        return 0 if report["ready"] else 2
    if args.runbook:
        data = json.loads(Path(args.runbook).read_text(encoding="utf-8"))
        print(render_runbook(data))
        return 0
    if args.checklist:
        for idx, chk in enumerate(SKILL_SPEC["checklist"], start=1):
            print(f"{idx}. [ ] {chk}")
        return 0

    print(json.dumps({
        "id": SKILL_SPEC["id"],
        "slug": SKILL_SPEC["slug"],
        "title": SKILL_SPEC["title"],
        "category": SKILL_SPEC["category"],
        "requiredInputCount": len(SKILL_SPEC["inputsRequired"]),
        "workflowStepCount": len(SKILL_SPEC["workflowSteps"]),
    }, indent=2, ensure_ascii=False))
    return 0


if __name__ == "__main__":
    sys.exit(main())
