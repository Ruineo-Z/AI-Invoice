//
//  Transaction.swift
//  AIInvoice
//
//  账单数据模型
//

import Foundation
import SwiftData

@Model
final class Transaction {
    var id: UUID
    var amount: Double              // 金额
    var type: TransactionType       // 收入/支出
    var category: String            // 分类（餐饮、交通、购物等）
    var note: String                // 备注
    var merchant: String?           // 商家名称
    var timestamp: Date             // 时间
    var source: String?             // 来源（手动/AI识别）

    init(
        amount: Double,
        type: TransactionType,
        category: String,
        note: String = "",
        merchant: String? = nil,
        timestamp: Date = Date(),
        source: String? = nil
    ) {
        self.id = UUID()
        self.amount = amount
        self.type = type
        self.category = category
        self.note = note
        self.merchant = merchant
        self.timestamp = timestamp
        self.source = source
    }
}

// 交易类型枚举
enum TransactionType: String, Codable {
    case income = "收入"
    case expense = "支出"
}
