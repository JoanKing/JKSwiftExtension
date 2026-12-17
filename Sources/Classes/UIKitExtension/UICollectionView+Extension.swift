//
//  UICollectionView+Extension.swift
//  JKSwiftExtension
//
//  Created by IronMan on 2020/12/16.
//

import UIKit

// MARK: - 一、基本的扩展
public extension UICollectionView {
    // MARK: 1.1、移动 item
    /// 允许手势移动Item，默认不允许
    func allowsMoveItem() {
        let gestureName = "JKSwiftExtension.collectionView.move"
        // 避免重复调用时叠加多个长按手势
        if gestureRecognizers?.contains(where: { $0.name == gestureName }) == true { return }
        // 长点击事件，做移动cell操作
        let longPressGesture = UILongPressGestureRecognizer(target: self, action: #selector(handleLongGestureMove))
        longPressGesture.name = gestureName
        self.addGestureRecognizer(longPressGesture)
    }
}

extension UICollectionView {
    // MARK: 长点击事件
    @objc private func handleLongGestureMove(_ gesture: UILongPressGestureRecognizer) {
        switch(gesture.state) {
        // 开始移动
        case UIGestureRecognizer.State.began:
            guard let gestureView = gesture.view else { return }
            let point = gesture.location(in: gestureView)
            if let selectedIndexPath = self.indexPathForItem(at: point) {
                // 开始移动
                self.beginInteractiveMovementForItem(at: selectedIndexPath)
            }
        case UIGestureRecognizer.State.changed:
            // 移动中
            guard let gestureView = gesture.view else { return }
            let point = gesture.location(in: gestureView)
            self.updateInteractiveMovementTargetPosition(point)
        case UIGestureRecognizer.State.ended:
            // 结束移动
            self.endInteractiveMovement()
        default:
            // 取消移动
            self.cancelInteractiveMovement()
        }
    }
}

// MARK: - 二、滚动和注册
public extension JKPOP where Base: UICollectionView {
    
    // MARK: 2.1、是否滚动到顶部
    /// 是否滚动到顶部
    /// - Parameter animated: 是否要动画
    func scrollToTop(animated: Bool) {
        base.setContentOffset(CGPoint(x: 0, y: -base.adjustedContentInset.top), animated: animated)
    }
    
    // MARK: 2.2、是否滚动到底部
    /// 是否滚动到底部
    /// - Parameter animated: 是否要动画
    func scrollToBottom(animated: Bool) {
        let minY = -base.adjustedContentInset.top
        let y = max(minY, base.contentSize.height - base.bounds.size.height + base.adjustedContentInset.bottom)
        base.setContentOffset(CGPoint(x: 0, y: y), animated: animated)
    }
    
    // MARK: 2.3、滚动到什么位置（CGPoint）
    /// 滚动到什么位置（CGPoint）
    /// - Parameter animated: 是否要动画
    func scrollToOffset(offsetX: CGFloat = 0, offsetY: CGFloat = 0, animated: Bool) {
        base.setContentOffset(CGPoint(x: offsetX, y: offsetY), animated: animated)
    }
    
    // MARK: 2.4、注册自定义cell
    /// 注册自定义cell
    /// - Parameter cellClass: UICollectionViewCell类型
    func register(cellClass: UICollectionViewCell.Type) {
        base.register(cellClass.self, forCellWithReuseIdentifier: cellClass.className)
    }
    
    // MARK: 2.5、注册Xib自定义cell
    /// 注册Xib自定义cell
    /// - Parameter nib: nib description
    func register(nib: UINib) {
        base.register(nib, forCellWithReuseIdentifier: nib.jk_reuseIdentifier)
    }
    
    // MARK: 2.6、创建UICollectionViewCell(注册后使用该方法)
    /// 创建UICollectionViewCell(注册后使用该方法)
    /// - Parameters:
    ///   - cellType: UICollectionViewCell类型
    ///   - indexPath: indexPath description
    /// - Returns: 返回UICollectionViewCell类型
    func dequeueReusableCell<T: UICollectionViewCell>(cellType: T.Type, cellForRowAt indexPath: IndexPath) -> T {
        guard let cell = base.dequeueReusableCell(withReuseIdentifier: cellType.className, for: indexPath) as? T else {
            fatalError("UICollectionViewCell 类型不匹配：期望 \(T.self)，请检查注册的 cell 类型与复用标识")
        }
        return cell
    }
    
    // MARK: 2.6.1、安全创建 UICollectionViewCell（类型不匹配时返回 nil）
    /// 安全创建 UICollectionViewCell（类型不匹配时返回 nil）
    /// - Parameters:
    ///   - cellType: UICollectionViewCell 类型
    ///   - indexPath: indexPath
    /// - Returns: 类型匹配的 cell，否则 nil
    func dequeueReusableCellOptional<T: UICollectionViewCell>(cellType: T.Type, cellForRowAt indexPath: IndexPath) -> T? {
        return base.dequeueReusableCell(withReuseIdentifier: cellType.className, for: indexPath) as? T
    }
    
    // MARK: 2.7、注册自定义: Section 的Header或者Footer
    /// 注册自定义: Section 的Header或者Footer
    /// - Parameters:
    ///   - reusableView: UICollectionReusableView类
    ///   - elementKind: elementKind： header：UICollectionView.elementKindSectionHeader  还是 footer：UICollectionView.elementKindSectionFooter
    func registerCollectionReusableView(reusableView: UICollectionReusableView.Type, forSupplementaryViewOfKind elementKind: String) {
        base.register(reusableView.self, forSupplementaryViewOfKind: elementKind, withReuseIdentifier: reusableView.className)
    }
    
    // MARK: 2.8、创建Section 的Header或者Footer(注册后使用该方法)
    /// 创建Section 的Header或者Footer(注册后使用该方法)
    /// - Parameters:
    ///   - reusableView: UICollectionReusableView类
    ///   - collectionView: collectionView
    ///   - elementKind:  header：UICollectionView.elementKindSectionHeader  还是 footer：UICollectionView.elementKindSectionFooter
    ///   - indexPath: indexPath description
    /// - Returns: 返回UICollectionReusableView类型
    func dequeueReusableSupplementaryView<T: UICollectionReusableView>(reusableView: T.Type, in collectionView: UICollectionView, ofKind elementKind: String, for indexPath: IndexPath) -> T {
        guard let view = collectionView.dequeueReusableSupplementaryView(ofKind: elementKind, withReuseIdentifier: reusableView.className, for: indexPath) as? T else {
            fatalError("UICollectionReusableView 类型不匹配：期望 \(T.self)，请检查注册的 supplementary view 类型与复用标识")
        }
        return view
    }
    
    // MARK: 2.8.1、安全创建 Section Header/Footer（类型不匹配时返回 nil）
    /// 安全创建 Section Header/Footer（类型不匹配时返回 nil）
    /// - Parameters:
    ///   - reusableView: UICollectionReusableView 类型
    ///   - collectionView: collectionView
    ///   - elementKind: header/footer
    ///   - indexPath: indexPath
    /// - Returns: 类型匹配的 view，否则 nil
    func dequeueReusableSupplementaryViewOptional<T: UICollectionReusableView>(reusableView: T.Type, in collectionView: UICollectionView, ofKind elementKind: String, for indexPath: IndexPath) -> T? {
        return collectionView.dequeueReusableSupplementaryView(ofKind: elementKind, withReuseIdentifier: reusableView.className, for: indexPath) as? T
    }
}
