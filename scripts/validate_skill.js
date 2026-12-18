#!/usr/bin/env node
"use strict";

const fs = require("fs");
const path = require("path");

const SKILL_SPEC = {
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
};

function buildTemplate() {
  const tpl = {};
  for (const item of SKILL_SPEC.inputsRequired) {
    tpl[item.field] = "";
  }
  return tpl;
}

function validateInput(payload) {
  const present = [];
  const missing = [];
  for (const item of SKILL_SPEC.inputsRequired) {
    const val = payload[item.field];
    if (val === undefined || val === null || String(val).trim() === "") missing.push(item.field);
    else present.push(item.field);
  }
  const total = SKILL_SPEC.inputsRequired.length;
  const score = total > 0 ? Math.round((present.length / total) * 1000) / 10 : 100;
  return { slug: SKILL_SPEC.slug, ready: missing.length === 0, readinessPercent: score, presentFields: present, missingFields: missing };
}

function main() {
  const args = process.argv.slice(2);
  const tplIdx = args.indexOf("--template");
  if (tplIdx !== -1 && args[tplIdx + 1]) {
    const target = path.resolve(args[tplIdx + 1]);
    fs.writeFileSync(target, JSON.stringify(buildTemplate(), null, 2) + "\n", "utf8");
    console.log("Created template:", target);
    return;
  }
  const valIdx = args.indexOf("--validate");
  if (valIdx !== -1 && args[valIdx + 1]) {
    const result = validateInput(JSON.parse(fs.readFileSync(path.resolve(args[valIdx + 1]), "utf8")));
    console.log(JSON.stringify(result, null, 2));
    if (!result.ready) process.exitCode = 2;
    return;
  }
  if (args.includes("--checklist")) {
    SKILL_SPEC.checklist.forEach((item, i) => console.log(`${i + 1}. [ ] ${item}`));
    return;
  }
  console.log(JSON.stringify({
    id: SKILL_SPEC.id,
    slug: SKILL_SPEC.slug,
    title: SKILL_SPEC.title,
    category: SKILL_SPEC.category,
    requiredFields: SKILL_SPEC.inputsRequired.map((x) => x.field),
  }, null, 2));
}

if (require.main === module) {
  main();
}

module.exports = { SKILL_SPEC, buildTemplate, validateInput };
