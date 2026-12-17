//
//  UITableView+Extension.swift
//  JKLive
//
//  Created by IronMan on 2020/8/28.
//  Copyright © 2020 王冲. All rights reserved.
//

import UIKit

// MARK: - 一、基本的扩展
public extension JKPOP where Base: UITableView {

    // MARK: 1.1、tableView 在 iOS 11 上的适配
    /// tableView 在 iOS 11 上的适配
    func tableViewNeverAdjustContentInset() {
        if #available(iOS 11, *) {
            self.base.estimatedRowHeight = 0
            self.base.estimatedSectionFooterHeight = 0
            self.base.estimatedSectionHeaderHeight = 0
            self.base.contentInsetAdjustmentBehavior = .never
        }
    }
    
    // MARK: 1.2、是否滚动到顶部
    /// 是否滚动到顶部
    /// - Parameter animated: 是否要动画
    func scrollToTop(animated: Bool) {
        base.setContentOffset(CGPoint(x: 0, y: -base.adjustedContentInset.top), animated: animated)
    }
    
    // MARK: 1.3、是否滚动到底部
    /// 是否滚动到底部
    /// - Parameter animated: 是否要动画
    func scrollToBottom(animated: Bool) {
        let minY = -base.adjustedContentInset.top
        let y = max(minY, base.contentSize.height - base.bounds.size.height + base.adjustedContentInset.bottom)
        base.setContentOffset(CGPoint(x: 0, y: y), animated: animated)
    }
    
    // MARK: 1.4、滚动到什么位置（CGPoint）
    /// 滚动到什么位置（CGPoint）
    /// - Parameter animated: 是否要动画
    func scrollToOffset(offsetX: CGFloat = 0, offsetY: CGFloat = 0, animated: Bool) {
        base.setContentOffset(CGPoint(x: offsetX, y: offsetY), animated: animated)
    }
    
    // MARK: 1.5、注册自定义cell
    /// 注册自定义cell
    /// - Parameter cellClass: UITableViewCell类型
    func register(cellClass: UITableViewCell.Type) {
        base.register(cellClass.self, forCellReuseIdentifier: cellClass.className)
    }
    
    // MARK: 1.6、注册Xib自定义cell
    /// 注册Xib自定义cell
    /// - Parameter nib: nib description
    func register(nib: UINib) {
        base.register(nib, forCellReuseIdentifier: nib.jk_reuseIdentifier)
    }
    
    // MARK: 1.7、创建UITableViewCell(注册后使用该方法)
    /// 创建UITableViewCell(注册后使用该方法)
    /// - Parameters:
    ///   - cellType: UITableViewCell类型
    ///   - indexPath: indexPath description
    /// - Returns: 返回UITableViewCell类型
    func dequeueReusableCell<T: UITableViewCell>(cellType: T.Type, cellForRowAt indexPath: IndexPath) -> T {
        guard let cell = base.dequeueReusableCell(withIdentifier: cellType.className, for: indexPath) as? T else {
            fatalError("UITableViewCell 类型不匹配：期望 \(T.self)，请检查注册的 cell 类型与复用标识")
        }
        return cell
    }
    
    // MARK: 1.7.1、安全创建 UITableViewCell（类型不匹配时返回 nil）
    /// 安全创建 UITableViewCell（类型不匹配时返回 nil）
    /// - Parameters:
    ///   - cellType: UITableViewCell 类型
    ///   - indexPath: indexPath
    /// - Returns: 类型匹配的 cell，否则 nil
    func dequeueReusableCellOptional<T: UITableViewCell>(cellType: T.Type, cellForRowAt indexPath: IndexPath) -> T? {
        return base.dequeueReusableCell(withIdentifier: cellType.className, for: indexPath) as? T
    }
    
    // MARK: 1.8、注册 Header/Footer 类
    /// 注册自定义 HeaderFooterView
    /// - Parameter headerFooterClass: UITableViewHeaderFooterView 类型
    func register(headerFooterClass: UITableViewHeaderFooterView.Type) {
        base.register(headerFooterClass.self, forHeaderFooterViewReuseIdentifier: headerFooterClass.className)
    }
    
    // MARK: 1.9、注册 Header/Footer XIB（可选）
    /// 注册 Header/Footer XIB（可选）
    /// - Parameter nib: nib description
    func registerHeaderFooterView(nib: UINib) {
        base.register(nib, forHeaderFooterViewReuseIdentifier: nib.jk_reuseIdentifier)
    }
    
    // MARK: 1.10、通用复用 Header/Footer 方法(注册后使用该方法)
    /// 通用复用 Header/Footer 方法
    /// - Parameter type: Header/Footer
    /// - Returns: description
    func dequeueReusableHeaderFooterView<T: UITableViewHeaderFooterView>(ofType type: T.Type) -> T? {
        return base.dequeueReusableHeaderFooterView(withIdentifier: type.className) as? T
    }
    
    // MARK: 1.11、给单个section整体cell加圆角
    /// 给单个section整体cell加圆角
    /// - Parameters:
    ///   - radius: 圆角大小
    ///   - fillColor: 整个cell的填充色
    ///   - cell: 透传cell
    ///   - indexPath: 透传indexPath
    ///   - insetByDx: cell距离左边的距离
    ///   - insetByDy: cell距离顶部的距离
    func addSectionCellCornerRadius(radius: CGFloat, fillColor: UIColor, willDisplay cell: UITableViewCell, forRowAt indexPath: IndexPath, insetByDx: CGFloat, insetByDy: CGFloat = 0) {
        // 设置cell 背景色为透明
        cell.backgroundColor = UIColor.clear
        // 创建两个layer
        let normalLayer = CAShapeLayer()
        let selectLayer = CAShapeLayer()
        // 获取显示区域大小
        let bounds = cell.bounds.insetBy(dx: insetByDx, dy: insetByDy)
        // 获取每组行数
        let rowNum = self.base.numberOfRows(inSection: indexPath.section)
        // 贝塞尔曲线
        var bezierPath: UIBezierPath = UIBezierPath()
        if rowNum == 1 {
            bezierPath = UIBezierPath(roundedRect: bounds, byRoundingCorners: .allCorners, cornerRadii: CGSize(width: radius, height: radius))
        } else {
            if (indexPath.row == 0) {
                // 每组第一行（添加左上和右上的圆角）
                bezierPath = UIBezierPath(roundedRect: bounds, byRoundingCorners: [.topLeft, .topRight], cornerRadii: CGSize(width: radius, height: radius))
            } else if (indexPath.row == rowNum - 1){
                // 每组最后一行（添加左下和右下的圆角）
                bezierPath = UIBezierPath(roundedRect: bounds, byRoundingCorners: [.bottomLeft, .bottomRight], cornerRadii: CGSize(width: radius, height: radius))
            } else {
                // 每组不是首位的行不设置圆角
                bezierPath = UIBezierPath(rect: bounds)
            }
        }
        // 把已经绘制好的贝塞尔曲线路径赋值给图层，然后图层根据path进行图像渲染render
        normalLayer.path = bezierPath.cgPath
        selectLayer.path = bezierPath.cgPath
        
        let nomarBgView = UIView(frame: bounds)
        // 设置填充颜色
        normalLayer.fillColor = fillColor.cgColor
        // 添加图层到nomarBgView中
        nomarBgView.layer.insertSublayer(normalLayer, at: 0)
        nomarBgView.backgroundColor = UIColor.clear
        cell.backgroundView = nomarBgView
        // 此时圆角显示就完成了，但是如果没有取消cell的点击效果，还是会出现一个灰色的长方形的形状，再用上面创建的selectLayer给cell添加一个selectedBackgroundView
        let selectBgView = UIView(frame: bounds)
        selectLayer.fillColor = fillColor.cgColor
        selectBgView.layer.insertSublayer(selectLayer, at: 0)
        selectBgView.backgroundColor = UIColor.clear
        cell.selectedBackgroundView = selectBgView
    }
    
    //MARK: 1.12、每段的cell数量
    /// 每段的cell数量
    /// - Parameter section: 段落
    /// - Returns: cell数量
    func sectionOfRowNumber(section: Int) -> Int {
        return self.base.numberOfRows(inSection: section)
    }
    
    //MARK: 1.13、是否是每个section的最后一个cell
    /// 是否是每个section的最后一个cell
    /// - Parameter indexPath: 透传indexPath
    /// - Returns: 结果
    func isLastCell(cellForRowAt indexPath: IndexPath) -> Bool {
        return self.base.numberOfRows(inSection: indexPath.section) == indexPath.row + 1
    }
    
    //MARK: 1.14、滚动 tableView 一段特定的距离
    /// 滚动 tableView 一段特定的距离
    /// - Parameters:
    ///   - distance: 要滚动的距离 (正值向下滚动，负值向上滚动)
    ///   - animated: 是否带有动画效果
    ///   - duration: 动画的持续时间
    func scrollBy(distance: CGFloat, animated: Bool, duration: TimeInterval = 0) {
        let current = self.base.contentOffset
        let target = CGPoint(x: current.x, y: current.y + distance)
        // 原实现递归调用自身（默认 duration = 0），会无限递归导致栈溢出
        if duration > 0 {
            UIView.animate(withDuration: duration) {
                self.base.contentOffset = target
            }
        } else {
            self.base.setContentOffset(target, animated: animated)
        }
    }
    
    // MARK: 1.15、判断cell是否在可见区域
    /// 判断cell是否在可见区域
    /// - Parameter indexPath: indexPath description
    /// - Returns: description
    func isCellVisible(indexPath: IndexPath) -> Bool {
        guard let visibleIndexPaths = self.base.indexPathsForVisibleRows, visibleIndexPaths.contains(indexPath) else {
            return false
        }
        return true
    }
}

// MARK: - 二、链式编程
public extension UITableView {
    
    // MARK: 2.1、设置 delegate 代理
    /// 设置 delegate 代理
    /// - Parameter delegate: delegate description
    /// - Returns: 返回自身
    @discardableResult
    func delegate(_ delegate: UITableViewDelegate?) -> Self {
        self.delegate = delegate
        return self
    }
    
    // MARK: 2.2、设置 dataSource 代理
    /// 设置 dataSource 代理
    /// - Parameter dataSource: dataSource description
    /// - Returns: 返回自身
    @discardableResult
    func dataSource(_ dataSource: UITableViewDataSource?) -> Self {
        self.dataSource = dataSource
        return self
    }
    
    // MARK: 2.3、设置行高
    /// 设置行高
    /// - Parameter height: 行高
    /// - Returns: 返回自身
    @discardableResult
    func rowHeight(_ height: CGFloat) -> Self {
        self.rowHeight = height
        return self
    }
    
    // MARK: 2.4、设置段头(sectionHeaderHeight)的高度
    /// 设置段头(sectionHeaderHeight)的高度
    /// - Parameter height: 段头的高度
    /// - Returns: 返回自身
    @discardableResult
    func sectionHeaderHeight(_ height: CGFloat) -> Self {
        self.sectionHeaderHeight = height
        return self
    }
    
    // MARK: 2.5、设置段尾(sectionHeaderHeight)的高度
    /// 设置段尾(sectionHeaderHeight)的高度
    /// - Parameter height: 段尾的高度
    /// - Returns: 返回自身
    @discardableResult
    func sectionFooterHeight(_ height: CGFloat) -> Self {
        self.sectionFooterHeight = height
        return self
    }
    
    // MARK: 2.6、设置一个默认cell高度
    /// 设置一个默认cell高度
    /// - Parameter height: 默认cell高度
    /// - Returns: 返回自身
    @discardableResult
    func estimatedRowHeight(_ height: CGFloat) -> Self {
        self.estimatedRowHeight = height
        return self
    }
    
    // MARK: 2.7、设置默认段头(estimatedSectionHeaderHeight)高度
    /// 设置默认段头(estimatedSectionHeaderHeight)高度
    /// - Parameter height: 段头高度
    /// - Returns: 返回自身
    @discardableResult
    func estimatedSectionHeaderHeight(_ height: CGFloat) -> Self {
        self.estimatedSectionHeaderHeight = height
        return self
    }
    
    // MARK: 2.8、设置默认段尾(estimatedSectionFooterHeight)高度
    /// 设置默认段尾(estimatedSectionFooterHeight)高度
    /// - Parameter height: 段尾高度
    /// - Returns: 返回自身
    @discardableResult
    func estimatedSectionFooterHeight(_ height: CGFloat) -> Self {
        self.estimatedSectionFooterHeight = height
        return self
    }
    
    // MARK: 2.9、设置分割线的样式
    /// 设置分割线的样式
    /// - Parameter style: 分割线的样式
    /// - Returns: 返回自身
    @discardableResult
    func separatorStyle(_ style: UITableViewCell.SeparatorStyle = .none) -> Self {
        self.separatorStyle = style
        return self
    }
    
    // MARK: 2.10、设置 UITableView 的头部 tableHeaderView
    /// 设置 UITableView 的头部 tableHeaderView
    /// - Parameter head: 头部 View
    /// - Returns: 返回自身
    @discardableResult
    func tableHeaderView(_ head: UIView?) -> Self {
        self.tableHeaderView = head
        return self
    }
    
    // MARK: 2.11、设置 UITableView 的尾部 tableFooterView
    /// 设置 UITableView 的尾部 tableFooterView
    /// - Parameter foot: 尾部 View
    /// - Returns: 返回自身
    @discardableResult
    func tableFooterView(_ foot: UIView?) -> Self {
        self.tableFooterView = foot
        return self
    }

    // MARK: 2.12、滚动到第几个IndexPath
    /// 滚动到第几个IndexPath
    /// - Parameters:
    ///   - indexPath: 第几个IndexPath
    ///   - scrollPosition: 滚动的方式
    ///   - animated: 是否要动画
    /// - Returns: 返回自身
    @discardableResult
    func scroll(to indexPath: IndexPath, at scrollPosition: UITableView.ScrollPosition = .middle, animated: Bool = true) -> Self {
        guard indexPath.section >= 0,
              indexPath.row >= 0,
              indexPath.section < self.numberOfSections,
              indexPath.row < self.numberOfRows(inSection: indexPath.section) else {
            // indexPath 不合法，不滚动
            return self
        }
        scrollToRow(at: indexPath, at: scrollPosition, animated: animated)
        return self
    }
    
    // MARK: 2.13、滚动到第几个row、第几个section
    /// 滚动到第几个row、第几个section
    /// - Parameters:
    ///   - row: 行索引
    ///   - section: 区域索引，默认为 0
    ///   - scrollPosition: 滚动位置，默认为 .middle
    ///   - animated: 是否要动画
    /// - Returns: 返回自身
    @discardableResult
    func scroll(row: Int, section: Int = 0, at scrollPosition: UITableView.ScrollPosition = .middle, animated: Bool = true) -> Self {
        guard row >= 0, section >= 0 else {
            // 非法参数，直接返回
            return self
        }
        let indexPath = IndexPath(row: row, section: section)
        return scroll(to: indexPath, at: scrollPosition, animated: animated)
    }
    
    // MARK: 2.14、滚动到最近选中的cell（选中的cell消失在屏幕中，触发事件可以滚动到选中的cell）
    /// 滚动到最近选中的cell（选中的cell消失在屏幕中，触发事件可以滚动到选中的cell）
    /// - Parameters:
    ///   - scrollPosition: 滚动的方式
    ///   - animated: 是否要动画
    /// - Returns: 返回自身
    @discardableResult
    func scrollToNearestSelectedRow(scrollPosition: UITableView.ScrollPosition = .middle, animated: Bool = true) -> Self {
        scrollToNearestSelectedRow(at: scrollPosition, animated: animated)
        return self
    }
}

// MARK: - 三、UITableView刷新相关事件
public extension JKPOP where Base: UITableView {
    
    // MARK: 3.01、安全刷新指定的 row
    /// 安全刷新指定的 row
    /// - Parameters:
    ///   - indexPath: 需要刷新的 IndexPath
    ///   - animation: 动画效果，默认为 .none
    func safeReloadRow(at indexPath: IndexPath, with animation: UITableView.RowAnimation = .none) {
        base.safeReloadRows(at: [indexPath], with: animation)
    }
    
    // MARK: 3.02、安全刷新指定的 rows
    /// 安全刷新指定的 rows
    /// - Parameters:
    ///   - indexPaths: 需要刷新的 IndexPath 数组
    ///   - animation: 动画效果，默认为 .none
    func safeReloadRows(at indexPaths: [IndexPath], with animation: UITableView.RowAnimation = .none) {
        base.safeReloadRows(at: indexPaths, with: animation)
    }
    
    // MARK: 3.03、安全刷新指定的 section
    /// 安全地重新加载指定的 section
    /// - Parameters:
    ///   - section: 要重新加载的 section 索引
    ///   - animation: 动画类型，默认为 .none
    func safeReloadSection(_ section: Int, with animation: UITableView.RowAnimation = .none) {
        base.safeReloadSections([section], with: animation)
    }
    
    // MARK: 3.04、安全刷新多个 sections
    /// 安全地重新加载多个 sections
    /// - Parameters:
    ///   - sections: 要重新加载的 section 索引数组
    ///   - animation: 动画类型，默认为 .automatic
    func safeReloadSections(_ sections: [Int], with animation: UITableView.RowAnimation = .automatic) {
        base.safeReloadSections(sections, with: animation)
    }
}

// MARK: - 辅助私有方法
extension UITableView {
    
    /// 安全地刷新指定的 IndexPaths
    /// - Parameters:
    ///   - indexPaths: 需要刷新的 IndexPath 数组
    ///   - animation: 动画效果
    fileprivate func safeReloadRows(at indexPaths: [IndexPath], with animation: UITableView.RowAnimation) {
        guard !indexPaths.isEmpty else {
            debugPrint("⚠️ IndexPaths 数组为空，无需刷新")
            return
        }
        
        executeOnMainThread { [weak self] in
            guard let self = self else { return }
            
            let validIndexPaths = self.filterValidIndexPaths(indexPaths)
            
            if validIndexPaths.isEmpty {
                debugPrint("⚠️ 所有 IndexPaths 都无效，跳过刷新")
                return
            }
            
            if validIndexPaths.count != indexPaths.count {
                let invalidPaths = indexPaths.filter { !self.isValidIndexPath($0) }
                debugPrint("⚠️ 跳过无效的 IndexPaths: \(invalidPaths)")
            }
            debugPrint("validIndexPaths：\(validIndexPaths)")
            self.reloadRows(at: validIndexPaths, with: animation)
        }
    }
    
    /// 安全地重新加载多个 sections
    /// - Parameters:
    ///   - sections: 要重新加载的 section 索引数组
    ///   - animation: 动画类型
    fileprivate func safeReloadSections(_ sections: [Int], with animation: UITableView.RowAnimation) {
        guard !sections.isEmpty else {
            debugPrint("⚠️ Sections 数组为空，无需刷新")
            return
        }
        
        executeOnMainThread { [weak self] in
            guard let self = self else { return }
            
            let validSections = sections.filter { self.isValidSection($0) }
            
            if validSections.isEmpty {
                return
            }
            
            if validSections.count != sections.count {
                let invalidSections = sections.filter { !self.isValidSection($0) }
                debugPrint("⚠️ 跳过无效的 sections: \(invalidSections)，当前总数: \(self.numberOfSections)")
            }
            
            let indexSet = IndexSet(validSections)
            self.reloadSections(indexSet, with: animation)
        }
    }
}

// MARK: - 验证辅助方法
private extension UITableView {
    
    /// 验证 IndexPath 是否有效
    /// - Parameter indexPath: 要验证的 IndexPath
    /// - Returns: 是否有效
    func isValidIndexPath(_ indexPath: IndexPath) -> Bool {
        return isValidSection(indexPath.section) &&
               indexPath.row >= 0 &&
               indexPath.row < numberOfRows(inSection: indexPath.section)
    }
    
    /// 验证 section 是否有效
    /// - Parameter section: 要验证的 section 索引
    /// - Returns: 是否有效
    func isValidSection(_ section: Int) -> Bool {
        return section >= 0 && section < numberOfSections
    }
    
    /// 过滤出有效的 IndexPaths
    /// - Parameter indexPaths: 要过滤的 IndexPath 数组
    /// - Returns: 有效的 IndexPath 数组
    func filterValidIndexPaths(_ indexPaths: [IndexPath]) -> [IndexPath] {
        return indexPaths.filter { isValidIndexPath($0) }
    }
    
    /// 在主线程执行代码块
    /// - Parameter block: 要执行的代码块
    func executeOnMainThread(_ block: @escaping () -> Void) {
        if Thread.isMainThread {
            block()
        } else {
            DispatchQueue.main.async(execute: block)
        }
    }
}
