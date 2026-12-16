//
//  UICollectionViewExtensionViewController.swift
//  JKSwiftExtension_Example
//
//  Created by IronMan on 2020/12/16.
//  Copyright © 2020 CocoaPods. All rights reserved.
//

import UIKit

class UICollectionViewExtensionViewController: BaseViewController {

    /// 演示数据
    private var items: [String] = (0..<50).map { "Item \($0)" }
    /// 当前是否使用第二套纯代码自定义 Cell
    private var useAlternateCell = false
    /// Header / Footer 的 kind
    private let headerKind = UICollectionView.elementKindSectionHeader
    private let footerKind = UICollectionView.elementKindSectionFooter
    /// 用于取消之前安排的自动移除
    private var hideGeneration = 0

    lazy var collectionView: UICollectionView = {
        let layout = UICollectionViewFlowLayout()
        layout.scrollDirection = .vertical
        layout.minimumLineSpacing = 10
        layout.minimumInteritemSpacing = 10
        layout.itemSize = CGSize(width: 80, height: 40)
        layout.sectionInset = UIEdgeInsets(top: 10, left: 10, bottom: 10, right: 10)
   
        let collection = UICollectionView(frame: .zero, collectionViewLayout: layout)
        collection.delegate = self
        collection.dataSource = self
        collection.backgroundColor = .white
        collection.jk.register(cellClass: JKCollectionViewDemoCell.self)
        // Header/Footer 预先注册，避免布局时 dequeue 未注册的视图
        collection.jk.registerCollectionReusableView(reusableView: JKCollectionViewDemoReusableView.self, forSupplementaryViewOfKind: headerKind)
        collection.jk.registerCollectionReusableView(reusableView: JKCollectionViewDemoReusableView.self, forSupplementaryViewOfKind: footerKind)
        return collection
    }()

    override func viewDidLoad() {
        super.viewDidLoad()
        
        headDataArray = ["一、基本的扩展", "二、滚动和注册"]
        dataArray = [["移动 item"], ["是否滚动到顶部", "是否滚动到底部", "滚动到什么位置（CGPoint）", "注册自定义cell", "注册另一种自定义cell（纯代码）", "创建UICollectionViewCell(注册后使用该方法)", "注册Section 的Header或者Footer", "创建Section 的Header或者Footer(注册后使用该方法)"]]
    }

    // MARK: - 测试辅助

    /// 显示 collectionView。
    /// - Parameters:
    ///   - autoHideAfter: 自动移除时间；传 nil 表示不自动移除（例如需要手势交互的测试）
    private func showCollectionView(autoHideAfter: TimeInterval? = 2.0) {
        hideGeneration += 1
        let generation = hideGeneration

        if collectionView.superview == nil {
            collectionView.frame = CGRect(x: 10, y: 150, width: 200, height: 300)
            view.addSubview(collectionView)
        }
        collectionView.reloadData()
        // 每次测试从顶部开始，避免上一次滚动位置影响 cellForItem / supplementaryView 的获取
        collectionView.setContentOffset(CGPoint(x: -collectionView.adjustedContentInset.left, y: -collectionView.adjustedContentInset.top), animated: false)
        collectionView.layoutIfNeeded()

        guard let autoHideAfter = autoHideAfter else { return }
        DispatchQueue.main.asyncAfter(deadline: .now() + autoHideAfter) { [weak self] in
            guard let self = self, self.hideGeneration == generation else { return }
            self.collectionView.removeFromSuperview()
        }
    }

    /// 注册并显示 Header / Footer
    private func registerSupplementaryViewsIfNeeded() {
        collectionView.jk.registerCollectionReusableView(reusableView: JKCollectionViewDemoReusableView.self, forSupplementaryViewOfKind: headerKind)
        collectionView.jk.registerCollectionReusableView(reusableView: JKCollectionViewDemoReusableView.self, forSupplementaryViewOfKind: footerKind)
        if let layout = collectionView.collectionViewLayout as? UICollectionViewFlowLayout {
            layout.headerReferenceSize = CGSize(width: 200, height: 30)
            layout.footerReferenceSize = CGSize(width: 200, height: 30)
        }
    }
}

// MARK: - 二、滚动和注册
extension UICollectionViewExtensionViewController {
    
    // MARK: 2.08、创建Section 的Header或者Footer(注册后使用该方法)
    @objc func test208() {
        registerSupplementaryViewsIfNeeded()
        showCollectionView(autoHideAfter: 2.5)

        let indexPath = IndexPath(item: 0, section: 0)
        // 不能脱离数据源直接 dequeue SupplementaryView，否则 UIKit 会抛
        // "Expected dequeued view to be returned to the collection view"
        // 数据源已经通过 dequeueReusableSupplementaryView 创建，这里直接取已创建的视图验证
        if let header = collectionView.supplementaryView(forElementKind: headerKind, at: indexPath) {
            JKPrint("获取 Header：\(type(of: header))")
        } else {
            JKPrint("Header 尚未创建")
        }
        // Footer 位于列表底部，滚动到底部后才会创建
        collectionView.jk.scrollToBottom(animated: false)
        collectionView.layoutIfNeeded()
        if let footer = collectionView.supplementaryView(forElementKind: footerKind, at: indexPath) {
            JKPrint("获取 Footer：\(type(of: footer))")
        } else {
            JKPrint("Footer 尚未创建")
        }
    }
    
    // MARK: 2.07、注册自定义: Section 的Header或者Footer
    @objc func test207() {
        // 设置 Header/Footer 尺寸后重新布局，CollectionView 会通过数据源创建它们
        registerSupplementaryViewsIfNeeded()
        showCollectionView(autoHideAfter: 2.5)
        JKPrint("已注册并显示 Header / Footer")
    }
    
    // MARK: 2.06、创建UICollectionViewCell(注册后使用该方法)
    @objc func test206() {
        showCollectionView(autoHideAfter: 2.5)
        let indexPath = IndexPath(item: 0, section: 0)
        // 同样不要脱离数据源直接 dequeue cell；数据源中已经使用
        // dequeueReusableCell(cellType:cellForRowAt:) 创建，这里取当前显示的 cell 验证
        if let cell = collectionView.cellForItem(at: indexPath) {
            JKPrint("当前 Cell：\(type(of: cell))")
        } else {
            JKPrint("当前 Cell 尚未创建")
        }
    }
    
    // MARK: 2.05、注册另一种自定义cell（纯代码）
    @objc func test205() {
        useAlternateCell = true
        collectionView.jk.register(cellClass: JKCollectionViewDemoAltCell.self)
        showCollectionView(autoHideAfter: 2.5)
    }
    
    // MARK: 2.04、注册自定义cell
    @objc func test204() {
        useAlternateCell = false
        collectionView.jk.register(cellClass: JKCollectionViewDemoCell.self)
        showCollectionView(autoHideAfter: 2.5)
    }
    
    // MARK: 2.03、滚动到什么位置（CGPoint）
    @objc func test203() {
        showCollectionView(autoHideAfter: 2.0)
        collectionView.jk.scrollToOffset(offsetX: 0, offsetY: 120, animated: true)
    }
    
    // MARK: 2.02、是否滚动到底部
    @objc func test202() {
        showCollectionView(autoHideAfter: 2.0)
        collectionView.jk.scrollToOffset(offsetX: 0, offsetY: 0, animated: false)
        collectionView.jk.scrollToBottom(animated: true)
    }
    
    // MARK: 2.01、是否滚动到顶部
    @objc func test201() {
        showCollectionView(autoHideAfter: 2.0)
        // 先滚到下面，再演示回到顶部
        collectionView.jk.scrollToOffset(offsetX: 0, offsetY: 300, animated: false)
        collectionView.jk.scrollToTop(animated: true)
    }
}

// MARK: - 一、基本的扩展
extension UICollectionViewExtensionViewController {
    
    // MARK: 1.01、移动 item
    @objc func test101() {
        // 移动需要长按拖拽，不自动移除
        showCollectionView(autoHideAfter: nil)
        collectionView.allowsMoveItem()
        JKPrint("长按 cell 拖动即可移动 item")
    }
}

extension UICollectionViewExtensionViewController: UICollectionViewDelegate, UICollectionViewDataSource, UICollectionViewDelegateFlowLayout {
    
    func numberOfSections(in collectionView: UICollectionView) -> Int {
        return 1
    }
    
    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        return items.count
    }
    
    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        if useAlternateCell {
            let cell = collectionView.jk.dequeueReusableCell(cellType: JKCollectionViewDemoAltCell.self, cellForRowAt: indexPath)
            cell.configure(items[indexPath.item])
            return cell
        } else {
            let cell = collectionView.jk.dequeueReusableCell(cellType: JKCollectionViewDemoCell.self, cellForRowAt: indexPath)
            cell.configure(items[indexPath.item])
            return cell
        }
    }
    
    func collectionView(_ collectionView: UICollectionView, viewForSupplementaryElementOfKind kind: String, at indexPath: IndexPath) -> UICollectionReusableView {
        let view = collectionView.jk.dequeueReusableSupplementaryView(reusableView: JKCollectionViewDemoReusableView.self, in: collectionView, ofKind: kind, for: indexPath)
        view.configure(kind == headerKind ? "Header" : "Footer")
        return view
    }
    
    // MARK: 能否移动
    func collectionView(_ collectionView: UICollectionView, canMoveItemAt indexPath: IndexPath) -> Bool {
        return true
    }
    
    // MARK: 移动cell结束
    func collectionView(_ collectionView: UICollectionView, moveItemAt sourceIndexPath: IndexPath, to destinationIndexPath: IndexPath) {
        guard sourceIndexPath.section == 0, destinationIndexPath.section == 0,
              sourceIndexPath.item < items.count else { return }
        let item = items.remove(at: sourceIndexPath.item)
        let insertIndex = min(max(destinationIndexPath.item, 0), items.count)
        items.insert(item, at: insertIndex)
        JKPrint("移动 item：\(sourceIndexPath.item) -> \(destinationIndexPath.item)")
    }
}

// MARK: - 测试用 Cell / Header Footer

/// 代码创建的 Cell
final class JKCollectionViewDemoCell: UICollectionViewCell {
    
    private let titleLabel: UILabel = {
        let label = UILabel()
        label.textAlignment = .center
        label.font = UIFont.systemFont(ofSize: 12)
        label.textColor = .darkGray
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()
    
    override init(frame: CGRect) {
        super.init(frame: frame)
        setupUI()
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setupUI()
    }
    
    private func setupUI() {
        contentView.backgroundColor = UIColor.systemBlue.withAlphaComponent(0.12)
        contentView.layer.cornerRadius = 4
        contentView.addSubview(titleLabel)
        NSLayoutConstraint.activate([
            titleLabel.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 4),
            titleLabel.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -4),
            titleLabel.topAnchor.constraint(equalTo: contentView.topAnchor),
            titleLabel.bottomAnchor.constraint(equalTo: contentView.bottomAnchor)
        ])
    }
    
    func configure(_ title: String) {
        titleLabel.text = title
    }
}

/// 另一套纯代码创建的 Cell
final class JKCollectionViewDemoAltCell: UICollectionViewCell {
    
    private let titleLabel: UILabel = {
        let label = UILabel()
        label.textAlignment = .center
        label.font = UIFont.systemFont(ofSize: 12, weight: .medium)
        label.textColor = .darkGray
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()
    
    override init(frame: CGRect) {
        super.init(frame: frame)
        setupUI()
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setupUI()
    }
    
    private func setupUI() {
        contentView.backgroundColor = UIColor.systemGreen.withAlphaComponent(0.18)
        contentView.layer.cornerRadius = 4
        contentView.addSubview(titleLabel)
        NSLayoutConstraint.activate([
            titleLabel.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 4),
            titleLabel.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -4),
            titleLabel.topAnchor.constraint(equalTo: contentView.topAnchor),
            titleLabel.bottomAnchor.constraint(equalTo: contentView.bottomAnchor)
        ])
    }
    
    func configure(_ title: String) {
        titleLabel.text = title
    }
}

/// Header / Footer
final class JKCollectionViewDemoReusableView: UICollectionReusableView {
    
    private let titleLabel: UILabel = {
        let label = UILabel()
        label.textAlignment = .center
        label.font = UIFont.systemFont(ofSize: 14, weight: .medium)
        label.textColor = .darkGray
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()
    
    override init(frame: CGRect) {
        super.init(frame: frame)
        setupUI()
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setupUI()
    }
    
    private func setupUI() {
        backgroundColor = .systemGray6
        addSubview(titleLabel)
        NSLayoutConstraint.activate([
            titleLabel.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 8),
            titleLabel.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -8),
            titleLabel.topAnchor.constraint(equalTo: topAnchor),
            titleLabel.bottomAnchor.constraint(equalTo: bottomAnchor)
        ])
    }
    
    func configure(_ title: String) {
        titleLabel.text = title
    }
}
