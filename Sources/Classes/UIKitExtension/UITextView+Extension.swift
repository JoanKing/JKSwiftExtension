//
//  UITextView+Extension.swift
//  JKSwiftExtension
//
//  Created by IronMan on 2020/9/24.
//

import UIKit

// MARK: - 一、基本的扩展
public extension UITextView {
    
}

// MARK: - 二、文本链接的扩展
public extension JKPOP where Base: UITextView {
    
    // MARK: 2.1、添加链接文本（链接为空时则表示普通文本）
    /// 添加链接文本（链接为空时则表示普通文本）
    /// - Parameters:
    ///   - string: 文本
    ///   - withURLString: 链接
    func appendLinkString(string: String, font: UIFont, withURLString: String = "") {
        // 原来的文本内容
        let attrString: NSMutableAttributedString = NSMutableAttributedString()
        attrString.append(self.base.attributedText)
        
        // 新增的文本内容（使用默认设置的字体样式）
        let attrs = [NSAttributedString.Key.font: font]
        let appendString = NSMutableAttributedString(string: string, attributes:attrs)
        // 判断是否是链接文字
        if withURLString != "" {
            let range:NSRange = NSMakeRange(0, appendString.length)
            appendString.beginEditing()
            appendString.addAttribute(NSAttributedString.Key.link, value:withURLString, range:range)
            appendString.endEditing()
        }
        // 合并新的文本
        attrString.append(appendString)
        // 设置合并后的文本
        self.base.attributedText = attrString
    }
    
    // MARK: 2.2、转换特殊符号标签字段
    /// 转换特殊符号标签字段
    func resolveHashTags() {
        guard let text = self.base.text, let font = self.base.font else { return }
        let attributedString = NSMutableAttributedString(string: text, attributes: [.font: font])
        // 原实现按 Character 累加位置且未判断 NSNotFound，含 #话题# 或多字节字符时会越界/直接崩溃；
        // 改为基于 UTF-16 的 NSRegularExpression 匹配
        let nsText = text as NSString
        let fullRange = NSRange(location: 0, length: nsText.length)
        let rules: [(pattern: String, scheme: String)] = [
            // @提及：前面不能是字母/数字/下划线，关键字为连续的字母/数字（兼容中文）
            ("(?<![A-Za-z0-9_])@([\\p{L}\\p{N}]+)", "test1:"),
            // #话题#
            ("#([\\p{L}\\p{N}]+)#", "test2:")
        ]
        for rule in rules {
            guard let regex = try? NSRegularExpression(pattern: rule.pattern) else { continue }
            for match in regex.matches(in: text, options: [], range: fullRange) {
                let keywordRange = match.range(at: 1)
                guard keywordRange.location != NSNotFound,
                      keywordRange.location + keywordRange.length <= nsText.length else { continue }
                let keyword = nsText.substring(with: keywordRange)
                // 确保链接的正确性，比如 url 链接直接用中文就会有问题
                guard let encodeKeyword = keyword.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) else { continue }
                attributedString.addAttribute(.link, value: rule.scheme + encodeKeyword, range: match.range)
            }
        }
        self.base.attributedText = attributedString
    }
    
}

// MARK: - 三、输入内容以及正则的配置
public extension JKPOP where Base: UITextView {
    // MARK: 3.1、限制字数的输入(可配置正则)(提示在：- (BOOL)textView:(UITextView *)textView shouldChangeTextInRange:(NSRange)range replacementText:(NSString *)text;方法里面调用)
    /// 限制字数的输入(可配置正则)
    /// - Parameters:
    ///   - range: 范围
    ///   - text: 输入的文字
    ///   - maxCharacters: 限制字数
    ///   - regex: 可输入内容(正则)
    ///   - isInterceptString: 复制文字进来，在字数限制的情况下，多余的字体是否截取掉，默认true
    ///   - isRemovePasteboardNewlineCharacters: 复制的内容是否移除前后的换行符
    ///   - isMarkedTextRangeCanInput: 高亮状态，原始数据如果小于限制 字数，默认不可以继续输入
    /// - Returns: 返回是否可输入
    ///
    /// 提示：注入想要处理复制的内容：使用的UITextView继承JKPastedTextView，也可以自己按照我的这种方式自己个性化处理
    func inputRestrictions(shouldChangeTextIn range: NSRange, replacementText text: String, maxCharacters: Int, regex: String?, isInterceptString: Bool = true, lenghType: StringTypeLength = .count, isRemovePasteboardNewlineCharacters: Bool = false, isMarkedTextRangeCanInput: Bool = false) -> Bool {
        guard !text.isEmpty else {
            return true
        }
        // 新建的 UITextView.text 为 nil，不能因此拒绝输入
        let oldContent = self.base.text ?? ""
        
        // 输入新的内容
        var inputingContent = text
        // 一次 shouldChange 回调消费掉粘贴标记，无论是否启用换行清理都复位，避免影响后续普通输入
        let pastedTextView = self.base as? JKPastedTextView
        let isPasting = pastedTextView?.isPasting ?? false
        if isPasting {
            pastedTextView?.isPasting = false
        }
        if isPasting, isRemovePasteboardNewlineCharacters {
            // 复制内容，只处理前后的空格和换行
            inputingContent = inputingContent.jk.removeBeginEndAllSapceAndLinefeed
            if let weakRegex = regex, !JKRegexHelper.match(inputingContent, pattern: weakRegex) {
                
                return false
            }
            let remainingLength = maxCharacters - oldContent.jk.typeLengh(lenghType)
            // 可以插入字符串
            let endString = getInputText(inputingContent: inputingContent, remainingLength: remainingLength, lenghType: lenghType)
            let newString = oldContent.jk.insertString(content: endString, locat: range.location)
            self.base.text = newString
            // 异步改变
            JKAsyncs.asyncDelayMain(0.1) {
                let endPosition = self.base.position(from: self.base.beginningOfDocument, offset: range.location + endString.count)
                if let endPosition = endPosition {
                    self.base.selectedTextRange = self.base.textRange(from: endPosition, to: endPosition)
                }
            }
            return false
        }
        
        if let markedTextRange = self.base.markedTextRange {
            // 获取标记的文本
            // let markedText = self.base.text(in: markedTextRange)
            // debugPrint("标记的文本: \(markedText ?? "")")
            // 有高亮
            if range.length == 0 {
                let oldContentLength = oldContent.jk.typeLengh(lenghType)
                if isMarkedTextRangeCanInput {
                    let markedRange = rangeFromTextRange(textRange: markedTextRange)
                    let markedRangeContent = oldContent.jk.replacingCharacters(range: markedRange)
                    if markedRangeContent.jk.typeLengh(lenghType) < maxCharacters {
                        return true
                    }
                }
                // 联想中
                return oldContentLength + 1 <= maxCharacters
            } else {
                // 正则的判断
                if let weakRegex = regex, !JKRegexHelper.match(inputingContent, pattern: weakRegex) {
                    return false
                }
                let markedRange = rangeFromTextRange(textRange: markedTextRange)
                let markedRangeString = oldContent.jk.replacingCharacters(range: markedRange)
                // 联想选中键盘
                let allContent = markedRangeString + inputingContent
                if allContent.jk.typeLengh(lenghType) > maxCharacters {
                    let remainingLength = maxCharacters - markedRangeString.jk.typeLengh(lenghType)
                    // 在此就需要遍历要输入的内容
                    let endString: String = getInputText(inputingContent: inputingContent, remainingLength: remainingLength, lenghType: lenghType)
                    let newContent = markedRangeString + endString
                    // debugPrint("content1：\(allContent) content2：\(newContent)")
                    self.base.text = newContent
                    // self.base.sendActions(for: .editingChanged)
                    return false
                }
            }
        } else {
            guard !inputingContent.jk.isNineKeyBoard() else {
                return (oldContent.jk.typeLengh(lenghType) - getSelectedRangeLength(lenghType: lenghType)) < maxCharacters
            }
            // 正则的判断
            if let weakRegex = regex, !JKRegexHelper.match(inputingContent, pattern: weakRegex) {
                return false
            }
            // 2、如果数字大于指定位数，不能输入
            guard oldContent.jk.typeLengh(lenghType) + inputingContent.jk.typeLengh(lenghType) - getSelectedRangeLength(lenghType: lenghType) <= maxCharacters else {
                // 判断字符串是否要截取
                guard isInterceptString else {
                    // 不截取，也就是不让输入进去
                    return false
                }
                let oldLength = oldContent.jk.typeLengh(lenghType)
                if oldLength < maxCharacters, (maxCharacters - oldLength) > 0 {
                    let remainingLength = maxCharacters - oldLength
                    let copyString = inputingContent.jk.removeBeginEndAllSpacefeed
                    // debugPrint("范围：\(range) copy的字符串：\(copyString) 长度：\(copyString.count)  截取的字符串：\(copyString.jk.sub(to: remainingLength))")
                    // 可以插入字符串
                    let replaceContent = copyString.jk.sub(to: remainingLength)
                    // let newString = oldContent.jk.insertString(content: replaceContent), locat: range.location)
                    let newString = oldContent.jk.replacingCharacters(range: range, replacingString: replaceContent)
                    // debugPrint("老的字符串：\(oldContent) 新的的字符串：\(newString) 长度：\(newString.count)")
                    self.base.text = newString
                    // 异步改变
                    JKAsyncs.asyncDelayMain(0.5) {
                        if let selectedRange = self.base.selectedTextRange {
                            if let newPosition = self.base.position(from: selectedRange.start, offset: remainingLength) {
                                self.base.selectedTextRange = self.base.textRange(from: newPosition, to: newPosition)
                            }
                        }
                    }
                }
                return false
            }
        }
        return true
    }
    
    func getInputText(inputingContent: String, remainingLength: Int, lenghType: StringTypeLength) -> String {
        // 在此就需要遍历要输入的内容
        var count = 0
        var endString: String = ""
        if lenghType == .customCountOfChars {
            for character in inputingContent {
                var cLength = 0
                if ("\(character)".jk.containsEmoji()) {
                    count += 1
                    cLength = 1
                } else {
                    count += 2
                    cLength = 2
                }
                if (endString.jk.typeLengh(lenghType) + cLength) > remainingLength {
                    break
                }
                endString = endString + "\(character)"
            }
        } else {
            // containsEmoji
            for character in inputingContent {
                let cLength = "\(character)".jk.typeLengh(lenghType)
                if (endString.jk.typeLengh(lenghType) + cLength) > remainingLength {
                    break
                }
                endString = endString + "\(character)"
            }
        }
        return endString
    }
    
    /// UITextRange 转 NSRange
    /// - Parameter textRange: UITextRange对象
    /// - Returns: NSRange
    private func rangeFromTextRange(textRange: UITextRange) -> NSRange {
        let location: Int = self.base.offset(from: self.base.beginningOfDocument, to: textRange.start)
        let length: Int = self.base.offset(from: textRange.start, to: textRange.end)
        return NSMakeRange(location, length)
    }
    
    /// 获取选中内容的长度
    /// - Parameter lenghType: 字符串取类型的长度
    /// - Returns: 长度
    private func getSelectedRangeLength(lenghType: StringTypeLength) -> Int {
        guard self.base.selectedRange.length > 0 else { return 0 }
        let selectedRangeText = self.base.text as NSString
        // 获取选中文字的内容
        let selectedText = selectedRangeText.substring(with: NSRange(location: self.base.selectedRange.location, length: self.base.selectedRange.length))
        // 获取选中文字的内容长度
        let selectedRangeLength = selectedText.jk.typeLengh(lenghType)
        // debugPrint("选中的长度：\(selectedRangeLength) 选中的内容：\(selectedText)")
        return selectedRangeLength
    }
}
