#!/usr/bin/env python3
"""Python runner and input validator for aia-llm-cost-router-prompt-cache."""

import argparse
import json
import sys
from pathlib import Path
from typing import Any, Dict, List

SKILL_SPEC: Dict[str, Any] = json.loads(r"""{
  "id": "460",
  "slug": "aia-llm-cost-router-prompt-cache",
  "title": "Tối ưu chi phí gọi API LLM bằng định tuyến mô hình và Prompt Caching",
  "description": "Thiết kế kiến trúc tối ưu chi phí và độ trễ khi gọi API LLM quy mô lớn: phân tầng độ khó tác vụ để định tuyến sang mô hình phù hợp (Model Routing), cấu trúc hóa Prompt để tận dụng Prompt Caching, cắt giảm token thừa và áp dụng Batch API.",
  "category": "AI Agent, Tự động hóa & BI Dữ liệu",
  "language": "vi",
  "nd30Compliant": false,
  "inputsRequired": [
    {
      "field": "Nhật ký sử dụng LLM hiện tại",
      "detail": "Thống kê số request/ngày, số input/output token trung bình, mô hình đang dùng và chi phí theo từng tính năng."
    },
    {
      "field": "Danh mục tác vụ & Yêu cầu độ trễ",
      "detail": "Phân loại tác vụ: Real-time chat (< 2s) vs Xử lý nền (Batch 24h), tác vụ đơn giản vs suy luận phức tạp."
    },
    {
      "field": "Bộ dữ liệu kiểm chuẩn chất lượng",
      "detail": "30-50 mẫu đầu vào/đầu ra chuẩn để đảm bảo việc chuyển sang mô hình nhỏ hơn không làm tụt chất lượng."
    },
    {
      "field": "Ngân sách mục tiêu & Ngưỡng cảnh báo",
      "detail": "Chi phí tối đa cho phép theo ngày/tháng và mức giảm chi phí kỳ vọng."
    }
  ],
  "workflowSteps": [
    {
      "stepTitle": "Kiểm toán Token và phân loại độ phức tạp tác vụ",
      "actions": [
        "Đo tỷ lệ Input Token vs Output Token cho từng endpoint; xác định 20% tính năng đang chiếm 80% tổng chi phí.",
        "Phân loại tác vụ thành 3 cấp: Tier 1 (phân loại, trích xuất đơn giản), Tier 2 (tóm tắt, RAG chuẩn), Tier 3 (suy luận đa bước, viết code phức tạp)."
      ]
    },
    {
      "stepTitle": "Thiết kế bộ định tuyến mô hình (Model Router) và Cascade",
      "actions": [
        "Định tuyến các tác vụ Tier 1 sang mô hình nhỏ/nhanh (chi phí thấp hơn 10-20 lần) và chỉ dùng mô hình lớn cho Tier 3.",
        "Áp dụng cơ chế Cascade cho tác vụ trung bình: thử mô hình nhỏ trước, nếu không đạt kiểm tra schema hoặc độ tin cậy thấp mới fallback sang mô hình lớn."
      ]
    },
    {
      "stepTitle": "Tái cấu trúc Prompt để kích hoạt Prompt Caching",
      "actions": [
        "Đặt toàn bộ phần tĩnh (System Prompt, quy tắc định dạng, bộ ví dụ few-shot, tài liệu nền chung) lên đầu prompt, đẩy toàn bộ biến động (câu hỏi người dùng, thời gian hiện tại) xuống cuối.",
        "Kiểm tra kích thước tiền tố tĩnh đạt ngưỡng tối thiểu của nhà cung cấp (ví dụ >= 1024 hoặc 2048 tokens) và theo dõi tỷ lệ Cache Hit Rate trên log API."
      ]
    },
    {
      "stepTitle": "Chuyển tác vụ không khẩn cấp sang Batch API và Semantic Cache",
      "actions": [
        "Gom các tác vụ chạy đêm (làm giàu dữ liệu sản phẩm, phân tích cảm xúc hàng loạt, chấm điểm CV theo lô) sang Batch API để giảm 50% đơn giá.",
        "Thêm lớp Semantic Cache (Redis/Vector) cho các câu hỏi lặp lại phổ biến (FAQ) để trả lời tức thì với chi phí LLM bằng 0."
      ]
    },
    {
      "stepTitle": "Cài đặt Budget Guardrails và kiểm định chất lượng sau tối ưu",
      "actions": [
        "Thiết lập giới hạn max_tokens hợp lý, cảnh báo chi phí theo ngày và ngắt mạch (circuit breaker) nếu một user/workflow gọi bất thường.",
        "Chạy so sánh A/B trên bộ dữ liệu kiểm chuẩn để xác nhận chất lượng đầu ra sau khi routing/nén prompt đạt >= 95% so với bản gốc."
      ]
    }
  ],
  "rules": [
    "Quy tắc vàng Prompt Caching: [Static System Instructions + Static Few-shot + Static Context] (Đầu) + [Dynamic User Input / Timestamp] (Cuối).",
    "Công thức tổng chi phí: Total_Cost = (Uncached_In * P_in + Cached_In * P_cache + Out * P_out) * (1 - Batch_Discount).",
    "Giới hạn bảo vệ Output: Luôn đặt max_tokens sát với nhu cầu thực tế và yêu cầu JSON ngắn gọn (bỏ lời giải thích thừa nếu không cần thiết)."
  ],
  "pitfalls": [
    "Chèn ngày giờ hiện tại (timestamp) hoặc ID phiên vào ngay dòng đầu tiên của System Prompt làm vô hiệu hóa hoàn toàn Prompt Caching.",
    "Hạ cấp toàn bộ sang mô hình nhỏ mà không chạy bộ test kiểm chuẩn khiến tỷ lệ lỗi JSON hoặc trả lời sai tăng vọt.",
    "Không đặt giới hạn số lần gọi hoặc max_tokens trong vòng lặp agent khiến một bug nhỏ đốt hết ngân sách tháng chỉ trong vài giờ."
  ],
  "checklist": [
    "Bảng kiểm toán chi phí Token hiện tại theo từng tính năng và phân tầng Tier 1/2/3.",
    "Kiến trúc Model Router & Fallback Cascade kèm cấu hình ngưỡng chuyển mô hình.",
    "Template Prompt đã tái cấu trúc chuẩn Prefix Caching và báo cáo Cache Hit Rate.",
    "Hệ thống giới hạn ngân sách (Quota/Rate Limit) và kết quả so sánh chất lượng trước/sau tối ưu."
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
