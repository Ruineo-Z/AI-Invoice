//
//  ContentView.swift
//  AIInvoice
//
//  主界面 - 账单列表
//

import SwiftUI
import SwiftData

struct ContentView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(ScreenshotProcessor.self) private var processor: ScreenshotProcessor?
    @Query(sort: \Transaction.timestamp, order: .reverse) private var transactions: [Transaction]
    @State private var showingAddSheet = false
    @State private var showingSettings = false

    var body: some View {
        NavigationStack {
            List {
                ForEach(transactions) { transaction in
                    TransactionRow(transaction: transaction)
                }
                .onDelete(perform: deleteTransactions)
            }
            .navigationTitle("记账")
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button {
                        showingSettings = true
                    } label: {
                        Label("设置", systemImage: "gearshape")
                    }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    EditButton()
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        showingAddSheet = true
                    } label: {
                        Label("添加", systemImage: "plus")
                    }
                }
            }
            .sheet(isPresented: $showingAddSheet) {
                AddTransactionView()
            }
            .sheet(isPresented: $showingSettings) {
                SettingsView()
            }
            .overlay {
                if transactions.isEmpty {
                    ContentUnavailableView(
                        "还没有账单",
                        systemImage: "chart.bar.doc.horizontal",
                        description: Text("点击右上角+号添加第一笔账单")
                    )
                }
            }
            // 显示AI识别状态
            .overlay(alignment: .bottom) {
                if let processor = processor {
                    if processor.isProcessing {
                        ProcessingBanner(message: "AI识别中...")
                    } else if let result = processor.lastResult {
                        ResultBanner(message: result, isError: false)
                    } else if let error = processor.lastError {
                        ResultBanner(message: error, isError: true)
                    }
                }
            }
        }
    }

    private func deleteTransactions(offsets: IndexSet) {
        withAnimation {
            for index in offsets {
                modelContext.delete(transactions[index])
            }
        }
    }
}

// 账单行视图
struct TransactionRow: View {
    let transaction: Transaction

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(transaction.category)
                        .font(.headline)

                    if let merchant = transaction.merchant {
                        Text("· \(merchant)")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }

                if !transaction.note.isEmpty {
                    Text(transaction.note)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Text(transaction.timestamp.formatted(date: .abbreviated, time: .shortened))
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
            }

            Spacer()

            Text(transaction.type == .income ? "+" : "-")
                .font(.headline)
                .foregroundStyle(transaction.type == .income ? .green : .red)
            +
            Text("¥\(transaction.amount, specifier: "%.2f")")
                .font(.headline)
                .foregroundStyle(transaction.type == .income ? .green : .red)
        }
        .padding(.vertical, 4)
    }
}

// 添加账单视图
struct AddTransactionView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    @State private var amount: String = ""
    @State private var type: TransactionType = .expense
    @State private var category: String = "餐饮"
    @State private var note: String = ""
    @State private var merchant: String = ""

    let categories = ["餐饮", "交通", "购物", "娱乐", "医疗", "教育", "住房", "其他"]

    var body: some View {
        NavigationStack {
            Form {
                Section("金额") {
                    HStack {
                        Text("¥")
                        TextField("0.00", text: $amount)
                            .keyboardType(.decimalPad)
                            .font(.title2)
                    }
                }

                Section("类型") {
                    Picker("类型", selection: $type) {
                        Text("支出").tag(TransactionType.expense)
                        Text("收入").tag(TransactionType.income)
                    }
                    .pickerStyle(.segmented)
                }

                Section("分类") {
                    Picker("分类", selection: $category) {
                        ForEach(categories, id: \.self) { cat in
                            Text(cat).tag(cat)
                        }
                    }
                }

                Section("详情") {
                    TextField("商家名称（可选）", text: $merchant)
                    TextField("备注（可选）", text: $note)
                }
            }
            .navigationTitle("添加账单")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") {
                        saveTransaction()
                    }
                    .disabled(amount.isEmpty || Double(amount) == nil)
                }
            }
        }
    }

    private func saveTransaction() {
        guard let amountValue = Double(amount) else { return }

        let transaction = Transaction(
            amount: amountValue,
            type: type,
            category: category,
            note: note,
            merchant: merchant.isEmpty ? nil : merchant,
            source: "手动"
        )

        modelContext.insert(transaction)
        dismiss()
    }
}

// 处理中提示
struct ProcessingBanner: View {
    let message: String

    var body: some View {
        HStack {
            ProgressView()
                .tint(.white)
            Text(message)
                .foregroundStyle(.white)
        }
        .padding()
        .background(.blue, in: RoundedRectangle(cornerRadius: 12))
        .padding()
        .transition(.move(edge: .bottom).combined(with: .opacity))
    }
}

// 结果提示
struct ResultBanner: View {
    let message: String
    let isError: Bool

    var body: some View {
        HStack {
            Image(systemName: isError ? "xmark.circle.fill" : "checkmark.circle.fill")
            Text(message)
        }
        .foregroundStyle(.white)
        .padding()
        .background(isError ? .red : .green, in: RoundedRectangle(cornerRadius: 12))
        .padding()
        .transition(.move(edge: .bottom).combined(with: .opacity))
    }
}

#Preview {
    ContentView()
        .modelContainer(for: Transaction.self, inMemory: true)
}
