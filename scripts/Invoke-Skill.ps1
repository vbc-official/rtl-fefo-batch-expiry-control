<#
.SYNOPSIS
PowerShell runner for standalone skill repository rtl-fefo-batch-expiry-control.
#>
[CmdletBinding()]
param(
    [ValidateSet('Info', 'Checklist', 'Template', 'Validate', 'InstallLocal', 'Playbook')]
    [string]$Mode = 'Info',
    [string]$Path = '',
    [string]$TargetDir = '.agents/skills/rtl-fefo-batch-expiry-control'
)

$ErrorActionPreference = 'Stop'
$SkillId = '205'
$SkillSlug = 'rtl-fefo-batch-expiry-control'
$RepoUrl = 'https://github.com/vbc-official/rtl-fefo-batch-expiry-control.git'

$RequiredInputs = @(
    @{ Field = 'Danh mục SKU quản lý theo Lô/Date'; Detail = 'Danh sách sản phẩm có hạn sử dụng, tổng vòng đời sản phẩm (Shelf Life - SL) từ NSX đến HSD.' },
    @{ Field = 'Chính sách tuổi đời tối thiểu'; Detail = 'Quy định % hạn sử dụng tối thiểu còn lại khi nhập kho (ví dụ >= 70% SL) và khi xuất bán cho khách (>= 50% SL).' },
    @{ Field = 'Phần mềm WMS/POS hỗ trợ Lot/EXP'; Detail = 'Khả năng nhập trường Số lô (Batch) và Ngày hết hạn (EXP) khi tạo phiếu nhập và gợi ý vị trí khi xuất.' },
    @{ Field = 'Khu vực cách ly hàng cận date'; Detail = 'Kệ/ô riêng biệt dành cho hàng sắp hết hạn (Near-expiry) và hàng đã hết hạn chờ hủy (Expired Quarantine).' }
)
$Checklist = @(
    'Quy trình SOP kiểm soát nhập - lưu trữ - xuất kho theo FEFO/FIFO.',
    'Bảng quy định ngưỡng %RSL nhập kho, xuất bán và xả hàng cho từng nhóm sản phẩm.',
    'Mẫu báo cáo cảnh báo hàng cận date theo tuần (mốc 90 - 60 - 30 ngày).',
    'Biểu mẫu Biên bản cách ly và tiêu hủy hàng quá hạn phục vụ kế toán thuế.'
)

$WorkflowSteps = @(
    @{ Step = 'Kiểm soát hạn sử dụng ngay tại cổng nhập kho (Inbound QC)'; Actions = @('Đo kiểm ngày sản xuất (NSX) và hạn sử dụng (HSD) của từng lô hàng khi nhận từ NCC; từ chối nhập nếu tuổi đời còn lại thấp hơn ngưỡng quy định (thường < 70%).', 'Ghi nhận chính xác Mã lô (Batch/Lot) và HSD lên phần mềm; không gộp chung 2 lô khác hạn sử dụng vào cùng một mã lô trên hệ thống.') },
    @{ Step = 'Sắp xếp lưu trữ và dán nhãn nhận diện trực quan (Put-away)'; Actions = @('Dán nhãn màu phân biệt theo tháng/quý hết hạn lên thùng carton (Color Coding) để nhân viên dễ nhận biết bằng mắt thường.', 'Sắp xếp hàng mới nhập (date xa) vào phía sau hoặc tầng trên, đẩy hàng date gần ra phía trước hoặc tầng lấy hàng (Pick face).') },
    @{ Step = 'Thực thi xuất kho theo quy tắc FEFO/FIFO'; Actions = @('Cấu hình phần mềm POS/WMS bắt buộc gợi ý xuất từ vị trí/lô có HSD gần nhất (FEFO) hoặc ngày nhập cũ nhất (FIFO).', 'Yêu cầu nhân viên soạn hàng quét mã vạch lô/vị trí để hệ thống xác nhận đúng lô cần xuất, chặn xuất nhầm lô mới.') },
    @{ Step = 'Cảnh báo sớm hàng cận date (Near-expiry Alert)'; Actions = @('Thiết lập báo cáo cảnh báo tự động theo các mốc (ví dụ: còn 90 ngày, 60 ngày, 30 ngày trước HSD).', 'Chuyển thông tin danh sách hàng cận date sang bộ phận Marketing/Bán hàng để chạy chương trình giảm giá, tặng kèm hoặc combo xả hàng kịp thời.') },
    @{ Step = 'Cách ly và tiêu hủy hàng quá hạn đúng quy định'; Actions = @('Ngay khi hàng chạm ngưỡng ngừng bán (ví dụ còn < 15-30 ngày tùy ngành) hoặc hết hạn, chuyển ngay sang khu vực cách ly (Quarantine), khóa xuất bán trên hệ thống.', 'Lập Hội đồng kiểm kê, Biên bản tiêu hủy hàng hết hạn kèm hình ảnh/hóa đơn dịch vụ tiêu hủy để làm căn cứ hạch toán chi phí hợp lệ.') }
)
$Rules = @(
    'Tỷ lệ tuổi đời sản phẩm còn lại (% Remaining Shelf Life): %RSL = ((HSD - Ngày hiện tại) / (HSD - NSX)) * 100%.',
    'Quy tắc 3 ngưỡng FEFO chuẩn: Nhập kho yêu cầu %RSL >= 70%; Xuất bán kênh hiện đại/TMĐT yêu cầu %RSL >= 50%; Dưới 30% kích hoạt cảnh báo xả hàng; 0% (hoặc dưới ngưỡng an toàn) bắt buộc khóa bán và hủy.',
    'Nguyên tắc lưu trữ: Một vị trí (Bin) chỉ chứa một SKU thuộc một Lô/HSD duy nhất tại một thời điểm (Single Lot per Bin) nếu không có vách ngăn rõ ràng.'
)

switch ($Mode) {
    'Info' {
        [PSCustomObject]@{
            Id = $SkillId
            Slug = $SkillSlug
            Title = 'Kiểm soát lô sản xuất, hạn sử dụng theo nguyên tắc FEFO/FIFO'
            Category = 'Bán lẻ, POS, Kho vận & Chuỗi cung ứng'
            RequiredInputs = $RequiredInputs.Count
            ChecklistItems = $Checklist.Count
            CloneCommand = "git clone $RepoUrl $TargetDir"
        } | Format-List
    }
    'Checklist' {
        for ($i = 0; $i -lt $Checklist.Count; $i++) {
            Write-Output ("{0}. [ ] {1}" -f ($i + 1), $Checklist[$i])
        }
    }
    'Playbook' {
        Write-Output "Playbook for $SkillSlug ($SkillId)"
        for ($i = 0; $i -lt $WorkflowSteps.Count; $i++) {
            Write-Output ("{0}. {1}" -f ($i + 1), $WorkflowSteps[$i].Step)
            foreach ($act in $WorkflowSteps[$i].Actions) { Write-Output "   - $act" }
        }
        Write-Output "Rules:"
        foreach ($r in $Rules) { Write-Output "  * $r" }
    }
    'Template' {
        $outPath = if ($Path) { $Path } else { "$SkillSlug-input.json" }
        $tpl = [ordered]@{}
        foreach ($item in $RequiredInputs) { $tpl[$item.Field] = '' }
        $tpl | ConvertTo-Json -Depth 4 | Set-Content -Path $outPath -Encoding UTF8
        Write-Output "Created template at $outPath"
    }
    'Validate' {
        if (-not $Path -or -not (Test-Path $Path)) { throw "Provide an existing JSON file via -Path." }
        $payload = Get-Content -Path $Path -Raw -Encoding UTF8 | ConvertFrom-Json
        $missing = @()
        $present = @()
        foreach ($item in $RequiredInputs) {
            $f = $item.Field
            $val = $payload.$f
            if ($null -eq $val -or [string]::IsNullOrWhiteSpace([string]$val)) { $missing += $f } else { $present += $f }
        }
        [PSCustomObject]@{ Skill = $SkillSlug; Ready = ($missing.Count -eq 0); Present = $present; Missing = $missing } | ConvertTo-Json -Depth 4
        if ($missing.Count -gt 0) { exit 2 }
    }
    'InstallLocal' {
        git clone $RepoUrl $TargetDir
    }
}
