<#
.SYNOPSIS
PowerShell runner for standalone skill repository aia-llm-cost-router-prompt-cache.
#>
[CmdletBinding()]
param(
    [ValidateSet('Info', 'Checklist', 'Template', 'Validate', 'InstallLocal', 'Playbook')]
    [string]$Mode = 'Info',
    [string]$Path = '',
    [string]$TargetDir = '.agents/skills/aia-llm-cost-router-prompt-cache'
)

$ErrorActionPreference = 'Stop'
$SkillId = '460'
$SkillSlug = 'aia-llm-cost-router-prompt-cache'
$RepoUrl = 'https://github.com/vbc-official/aia-llm-cost-router-prompt-cache.git'

$RequiredInputs = @(
    @{ Field = 'Nhật ký sử dụng LLM hiện tại'; Detail = 'Thống kê số request/ngày, số input/output token trung bình, mô hình đang dùng và chi phí theo từng tính năng.' },
    @{ Field = 'Danh mục tác vụ & Yêu cầu độ trễ'; Detail = 'Phân loại tác vụ: Real-time chat (< 2s) vs Xử lý nền (Batch 24h), tác vụ đơn giản vs suy luận phức tạp.' },
    @{ Field = 'Bộ dữ liệu kiểm chuẩn chất lượng'; Detail = '30-50 mẫu đầu vào/đầu ra chuẩn để đảm bảo việc chuyển sang mô hình nhỏ hơn không làm tụt chất lượng.' },
    @{ Field = 'Ngân sách mục tiêu & Ngưỡng cảnh báo'; Detail = 'Chi phí tối đa cho phép theo ngày/tháng và mức giảm chi phí kỳ vọng.' }
)
$Checklist = @(
    'Bảng kiểm toán chi phí Token hiện tại theo từng tính năng và phân tầng Tier 1/2/3.',
    'Kiến trúc Model Router & Fallback Cascade kèm cấu hình ngưỡng chuyển mô hình.',
    'Template Prompt đã tái cấu trúc chuẩn Prefix Caching và báo cáo Cache Hit Rate.',
    'Hệ thống giới hạn ngân sách (Quota/Rate Limit) và kết quả so sánh chất lượng trước/sau tối ưu.'
)

$WorkflowSteps = @(
    @{ Step = 'Kiểm toán Token và phân loại độ phức tạp tác vụ'; Actions = @('Đo tỷ lệ Input Token vs Output Token cho từng endpoint; xác định 20% tính năng đang chiếm 80% tổng chi phí.', 'Phân loại tác vụ thành 3 cấp: Tier 1 (phân loại, trích xuất đơn giản), Tier 2 (tóm tắt, RAG chuẩn), Tier 3 (suy luận đa bước, viết code phức tạp).') },
    @{ Step = 'Thiết kế bộ định tuyến mô hình (Model Router) và Cascade'; Actions = @('Định tuyến các tác vụ Tier 1 sang mô hình nhỏ/nhanh (chi phí thấp hơn 10-20 lần) và chỉ dùng mô hình lớn cho Tier 3.', 'Áp dụng cơ chế Cascade cho tác vụ trung bình: thử mô hình nhỏ trước, nếu không đạt kiểm tra schema hoặc độ tin cậy thấp mới fallback sang mô hình lớn.') },
    @{ Step = 'Tái cấu trúc Prompt để kích hoạt Prompt Caching'; Actions = @('Đặt toàn bộ phần tĩnh (System Prompt, quy tắc định dạng, bộ ví dụ few-shot, tài liệu nền chung) lên đầu prompt, đẩy toàn bộ biến động (câu hỏi người dùng, thời gian hiện tại) xuống cuối.', 'Kiểm tra kích thước tiền tố tĩnh đạt ngưỡng tối thiểu của nhà cung cấp (ví dụ >= 1024 hoặc 2048 tokens) và theo dõi tỷ lệ Cache Hit Rate trên log API.') },
    @{ Step = 'Chuyển tác vụ không khẩn cấp sang Batch API và Semantic Cache'; Actions = @('Gom các tác vụ chạy đêm (làm giàu dữ liệu sản phẩm, phân tích cảm xúc hàng loạt, chấm điểm CV theo lô) sang Batch API để giảm 50% đơn giá.', 'Thêm lớp Semantic Cache (Redis/Vector) cho các câu hỏi lặp lại phổ biến (FAQ) để trả lời tức thì với chi phí LLM bằng 0.') },
    @{ Step = 'Cài đặt Budget Guardrails và kiểm định chất lượng sau tối ưu'; Actions = @('Thiết lập giới hạn max_tokens hợp lý, cảnh báo chi phí theo ngày và ngắt mạch (circuit breaker) nếu một user/workflow gọi bất thường.', 'Chạy so sánh A/B trên bộ dữ liệu kiểm chuẩn để xác nhận chất lượng đầu ra sau khi routing/nén prompt đạt >= 95% so với bản gốc.') }
)
$Rules = @(
    'Quy tắc vàng Prompt Caching: [Static System Instructions + Static Few-shot + Static Context] (Đầu) + [Dynamic User Input / Timestamp] (Cuối).',
    'Công thức tổng chi phí: Total_Cost = (Uncached_In * P_in + Cached_In * P_cache + Out * P_out) * (1 - Batch_Discount).',
    'Giới hạn bảo vệ Output: Luôn đặt max_tokens sát với nhu cầu thực tế và yêu cầu JSON ngắn gọn (bỏ lời giải thích thừa nếu không cần thiết).'
)

switch ($Mode) {
    'Info' {
        [PSCustomObject]@{
            Id = $SkillId
            Slug = $SkillSlug
            Title = 'Tối ưu chi phí gọi API LLM bằng định tuyến mô hình và Prompt Caching'
            Category = 'AI Agent, Tự động hóa & BI Dữ liệu'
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
