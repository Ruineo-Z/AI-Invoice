//
//  AIService.swift
//  AIInvoice
//
//  AI图片识别服务 - 使用智谱GLM-4.5V
//

import Foundation
import UIKit

class AIService {
    static let shared = AIService()

    // 从UserDefaults读取API Key
    var apiKey: String? {
        UserDefaults(suiteName: "group.com.ruinow.AIInvoice")?.string(forKey: "zhipu_api_key")
    }

    // 分析截图，提取账单信息
    func analyzeReceipt(image: UIImage) async throws -> TransactionData {
        guard let apiKey = apiKey else {
            throw AIServiceError.noAPIKey
        }

        // 转换图片为base64
        guard let imageData = image.jpegData(compressionQuality: 0.8) else {
            throw AIServiceError.imageProcessingFailed
        }
        let base64Image = imageData.base64EncodedString()

        // 智谱API地址
        let url = URL(string: "https://open.bigmodel.cn/api/paas/v4/chat/completions")!
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.timeoutInterval = 60

        let prompt = """
        分析这张截图，提取账单信息。这可能是支付宝、微信支付、银行app的截图。

        请提取以下信息：
        1. 金额（必须是数字）
        2. 判断是支出还是收入
        3. 商家名称
        4. 交易类型分类（餐饮、交通、购物、娱乐、医疗、教育、住房、其他）
        5. 备注信息

        **重要**：只返回纯JSON，不要任何markdown格式，不要```json```标记。

        JSON格式：
        {
            "amount": 89.00,
            "type": "expense",
            "merchant": "星巴克",
            "category": "餐饮",
            "note": "咖啡",
            "confidence": 0.95
        }

        type只能是"expense"或"income"。
        category只能是：餐饮、交通、购物、娱乐、医疗、教育、住房、其他 之一。
        如果无法识别，返回：{"error": "无法识别账单信息", "confidence": 0.0}
        """

        // 智谱API格式
        let payload: [String: Any] = [
            "model": "glm-4.5v",
            "messages": [
                [
                    "role": "user",
                    "content": [
                        ["type": "text", "text": prompt],
                        ["type": "image_url", "image_url": ["url": "data:image/jpeg;base64,\(base64Image)"]]
                    ]
                ]
            ],
            "max_tokens": 300
        ]

        request.httpBody = try JSONSerialization.data(withJSONObject: payload)

        // 发送请求
        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw AIServiceError.invalidResponse
        }

        guard httpResponse.statusCode == 200 else {
            if let errorString = String(data: data, encoding: .utf8) {
                print("API Error: \(errorString)")
            }
            throw AIServiceError.apiError(statusCode: httpResponse.statusCode)
        }

        // 解析响应
        let result = try JSONDecoder().decode(ZhipuResponse.self, from: data)
        guard let content = result.choices.first?.message.content else {
            throw AIServiceError.noContent
        }

        // 清理可能的markdown标记
        let cleanContent = content
            .replacingOccurrences(of: "```json", with: "")
            .replacingOccurrences(of: "```", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)

        guard let jsonData = cleanContent.data(using: .utf8) else {
            throw AIServiceError.invalidJSON
        }

        let transactionData = try JSONDecoder().decode(TransactionData.self, from: jsonData)

        if let error = transactionData.error {
            throw AIServiceError.recognitionFailed(error)
        }

        return transactionData
    }
}

// MARK: - 数据模型

struct TransactionData: Codable {
    let amount: Double?
    let type: String?
    let merchant: String?
    let category: String?
    let note: String?
    let confidence: Double?
    let error: String?

    func toTransaction() -> Transaction? {
        guard let amount = amount,
              let typeStr = type,
              let category = category else {
            return nil
        }

        let transactionType: TransactionType = typeStr == "income" ? .income : .expense

        return Transaction(
            amount: amount,
            type: transactionType,
            category: category,
            note: note ?? "",
            merchant: merchant,
            source: "AI识别"
        )
    }
}

struct ZhipuResponse: Codable {
    let choices: [Choice]

    struct Choice: Codable {
        let message: Message
    }

    struct Message: Codable {
        let content: String
    }
}

enum AIServiceError: LocalizedError {
    case noAPIKey
    case imageProcessingFailed
    case invalidResponse
    case apiError(statusCode: Int)
    case noContent
    case invalidJSON
    case recognitionFailed(String)

    var errorDescription: String? {
        switch self {
        case .noAPIKey:
            return "请先在设置中配置智谱API Key"
        case .imageProcessingFailed:
            return "图片处理失败"
        case .invalidResponse:
            return "无效的响应"
        case .apiError(let code):
            return "API错误: \(code)"
        case .noContent:
            return "AI没有返回内容"
        case .invalidJSON:
            return "JSON解析失败"
        case .recognitionFailed(let message):
            return message
        }
    }
}
