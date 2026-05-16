import Cocoa
import LocalAuthentication

class ViewController: NSViewController {

    var tableView: NSTableView!
    var addButton: NSButton!
    var editButton: NSButton!
    var deleteButton: NSButton!
    var unlockButton: NSButton!
    var statusLabel: NSTextField!
    var copyUserButton: NSButton!
    var copyPassButton: NSButton!
    
    private var passwords: [PasswordEntry] = []
    private var isUnlocked = false
    
    override func loadView() {
        self.view = NSView(frame: NSRect(x: 0, y: 0, width: 800, height: 500))
    }
    
    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
    }
    
    private func setupUI() {
        let scrollView = NSScrollView(frame: NSRect(x: 20, y: 70, width: 760, height: 410))
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        scrollView.hasVerticalScroller = true
        scrollView.hasHorizontalScroller = true
        scrollView.autoresizingMask = [.width, .height]
        
        tableView = NSTableView(frame: scrollView.bounds)
        tableView.delegate = self
        tableView.dataSource = self
        tableView.allowsMultipleSelection = false
        tableView.allowsColumnResizing = true
        
        let col1 = NSTableColumn(identifier: NSUserInterfaceItemIdentifier(rawValue: "title"))
        col1.title = "标题"
        col1.width = 250
        col1.minWidth = 40
        col1.maxWidth = 1000
        tableView.addTableColumn(col1)
        
        let col2 = NSTableColumn(identifier: NSUserInterfaceItemIdentifier(rawValue: "username"))
        col2.title = "用户名"
        col2.width = 250
        col2.minWidth = 40
        col2.maxWidth = 1000
        tableView.addTableColumn(col2)
        
        let col3 = NSTableColumn(identifier: NSUserInterfaceItemIdentifier(rawValue: "password"))
        col3.title = "密码"
        col3.width = 250
        col3.minWidth = 40
        col3.maxWidth = 1000
        tableView.addTableColumn(col3)
        
        scrollView.documentView = tableView
        view.addSubview(scrollView)
        
        addButton = NSButton(frame: NSRect(x: 20, y: 20, width: 80, height: 32))
        addButton.title = "添加"
        addButton.bezelStyle = .rounded
        addButton.target = self
        addButton.action = #selector(addButtonClicked(_:))
        view.addSubview(addButton)
        
        editButton = NSButton(frame: NSRect(x: 110, y: 20, width: 80, height: 32))
        editButton.title = "编辑"
        editButton.bezelStyle = .rounded
        editButton.target = self
        editButton.action = #selector(editButtonClicked(_:))
        view.addSubview(editButton)
        
        deleteButton = NSButton(frame: NSRect(x: 200, y: 20, width: 80, height: 32))
        deleteButton.title = "删除"
        deleteButton.bezelStyle = .rounded
        deleteButton.target = self
        deleteButton.action = #selector(deleteButtonClicked(_:))
        view.addSubview(deleteButton)
        
        copyUserButton = NSButton(frame: NSRect(x: 300, y: 20, width: 120, height: 32))
        copyUserButton.title = "复制用户名"
        copyUserButton.bezelStyle = .rounded
        copyUserButton.target = self
        copyUserButton.action = #selector(copyUsername(_:))
        view.addSubview(copyUserButton)
        
        copyPassButton = NSButton(frame: NSRect(x: 430, y: 20, width: 120, height: 32))
        copyPassButton.title = "复制密码"
        copyPassButton.bezelStyle = .rounded
        copyPassButton.target = self
        copyPassButton.action = #selector(copyPassword(_:))
        view.addSubview(copyPassButton)
        
        statusLabel = NSTextField(frame: NSRect(x: 560, y: 25, width: 200, height: 22))
        statusLabel.stringValue = "已锁定"
        statusLabel.isEditable = false
        statusLabel.isBezeled = false
        statusLabel.backgroundColor = .clear
        view.addSubview(statusLabel)
        
        unlockButton = NSButton(frame: NSRect(x: 660, y: 20, width: 120, height: 32))
        unlockButton.title = "解锁"
        unlockButton.bezelStyle = .rounded
        unlockButton.target = self
        unlockButton.action = #selector(unlockButtonClicked(_:))
        view.addSubview(unlockButton)
        
        NSLayoutConstraint.activate([
            scrollView.topAnchor.constraint(equalTo: view.topAnchor, constant: 20),
            scrollView.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 20),
            scrollView.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -20),
            scrollView.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -70),
            
            addButton.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 20),
            addButton.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -20),
            
            editButton.leadingAnchor.constraint(equalTo: addButton.trailingAnchor, constant: 10),
            editButton.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -20),
            
            deleteButton.leadingAnchor.constraint(equalTo: editButton.trailingAnchor, constant: 10),
            deleteButton.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -20),
            
            copyUserButton.leadingAnchor.constraint(equalTo: deleteButton.trailingAnchor, constant: 20),
            copyUserButton.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -20),
            
            copyPassButton.leadingAnchor.constraint(equalTo: copyUserButton.trailingAnchor, constant: 10),
            copyPassButton.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -20),
            
            unlockButton.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -20),
            unlockButton.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -20),
            
            statusLabel.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            statusLabel.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -25),
        ])
        
        updateUIState()
    }
    
    private func updateUIState() {
        addButton.isEnabled = isUnlocked
        editButton.isEnabled = isUnlocked && tableView.selectedRow >= 0
        deleteButton.isEnabled = isUnlocked && tableView.selectedRow >= 0
        unlockButton.isHidden = isUnlocked
        copyUserButton.isEnabled = isUnlocked && tableView.selectedRow >= 0
        copyPassButton.isEnabled = isUnlocked && tableView.selectedRow >= 0
        
        if isUnlocked {
            statusLabel.stringValue = "已解锁 - \(passwords.count) 个密码"
        } else {
            statusLabel.stringValue = "已锁定 - 点击解锁按钮访问密码"
        }
    }
    
    @objc func unlockButtonClicked(_ sender: NSButton) {
        PasswordStore.shared.authenticateUser(reason: "验证以访问您的密码") { [weak self] success, error in
            guard let self = self else { return }
            
            if success {
                self.loadPasswords()
            } else if let error = error {
                self.showAlert(message: "认证失败: \(error.localizedDescription)")
            } else {
                self.showAlert(message: "认证失败，请重试")
            }
        }
    }
    
    private func loadPasswords() {
        do {
            passwords = try PasswordStore.shared.loadPasswords()
            isUnlocked = true
            tableView.reloadData()
            updateUIState()
        } catch {
            showAlert(message: "加载密码失败: \(error.localizedDescription)")
        }
    }
    
    @objc func addButtonClicked(_ sender: NSButton) {
        showPasswordEditor(entry: nil)
    }
    
    @objc func editButtonClicked(_ sender: NSButton) {
        guard tableView.selectedRow >= 0, tableView.selectedRow < passwords.count else { return }
        let entry = passwords[tableView.selectedRow]
        showPasswordEditor(entry: entry)
    }
    
    @objc func deleteButtonClicked(_ sender: NSButton) {
        guard tableView.selectedRow >= 0, tableView.selectedRow < passwords.count else { return }
        let entry = passwords[tableView.selectedRow]
        
        let alert = NSAlert()
        alert.messageText = "确认删除"
        alert.informativeText = "确定要删除 \"\(entry.title)\" 吗？"
        alert.addButton(withTitle: "删除")
        alert.addButton(withTitle: "取消")
        alert.alertStyle = .warning
        
        if alert.runModal() == .alertFirstButtonReturn {
            do {
                try PasswordStore.shared.deletePassword(entry)
                passwords.remove(at: tableView.selectedRow)
                tableView.reloadData()
                updateUIState()
            } catch {
                showAlert(message: "删除失败: \(error.localizedDescription)")
            }
        }
    }
    
    private func showPasswordEditor(entry: PasswordEntry?) {
        let isEditing = entry != nil
        
        let alert = NSAlert()
        alert.messageText = isEditing ? "编辑密码" : "添加密码"
        
        let stackView = NSStackView(frame: NSRect(x: 0, y: 0, width: 300, height: 200))
        stackView.orientation = .vertical
        stackView.spacing = 10
        
        let titleField = NSTextField(frame: NSRect(x: 0, y: 0, width: 280, height: 24))
        titleField.placeholderString = "标题"
        titleField.stringValue = entry?.title ?? ""
        
        let usernameField = NSTextField(frame: NSRect(x: 0, y: 0, width: 280, height: 24))
        usernameField.placeholderString = "用户名/邮箱"
        usernameField.stringValue = entry?.username ?? ""
        
        let passwordField = NSSecureTextField(frame: NSRect(x: 0, y: 0, width: 280, height: 24))
        passwordField.placeholderString = "密码"
        passwordField.stringValue = entry?.password ?? ""
        
        let showButton = NSButton(frame: NSRect(x: 0, y: 0, width: 100, height: 24))
        showButton.title = "显示密码"
        showButton.setButtonType(.toggle)
        showButton.target = self
        showButton.action = #selector(togglePasswordVisibility(_:))
        
        let urlField = NSTextField(frame: NSRect(x: 0, y: 0, width: 280, height: 24))
        urlField.placeholderString = "网址 (可选)"
        urlField.stringValue = entry?.url ?? ""
        
        let notesField = NSTextField(frame: NSRect(x: 0, y: 0, width: 280, height: 60))
        notesField.placeholderString = "备注 (可选)"
        notesField.stringValue = entry?.notes ?? ""
        
        stackView.addArrangedSubview(titleField)
        stackView.addArrangedSubview(usernameField)
        
        let passwordStack = NSStackView(frame: NSRect(x: 0, y: 0, width: 280, height: 24))
        passwordStack.orientation = .horizontal
        passwordStack.spacing = 5
        passwordStack.addArrangedSubview(passwordField)
        passwordStack.addArrangedSubview(showButton)
        stackView.addArrangedSubview(passwordStack)
        
        stackView.addArrangedSubview(urlField)
        stackView.addArrangedSubview(notesField)
        
        alert.accessoryView = stackView
        alert.addButton(withTitle: isEditing ? "保存" : "添加")
        alert.addButton(withTitle: "取消")
        
        if alert.runModal() == .alertFirstButtonReturn {
            let title = titleField.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
            let username = usernameField.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
            let password = passwordField.stringValue
            let url = urlField.stringValue.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : urlField.stringValue
            let notes = notesField.stringValue.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : notesField.stringValue
            
            guard !title.isEmpty, !username.isEmpty, !password.isEmpty else {
                showAlert(message: "标题、用户名和密码不能为空")
                return
            }
            
            do {
                if isEditing, var existingEntry = entry {
                    existingEntry.title = title
                    existingEntry.username = username
                    existingEntry.password = password
                    existingEntry.url = url
                    existingEntry.notes = notes
                    try PasswordStore.shared.updatePassword(existingEntry)
                } else {
                    try PasswordStore.shared.addPassword(title: title, username: username, password: password, url: url, notes: notes)
                }
                loadPasswords()
            } catch {
                showAlert(message: "保存失败: \(error.localizedDescription)")
            }
        }
    }
    
    @objc private func togglePasswordVisibility(_ sender: NSButton) {
        if let stackView = sender.superview as? NSStackView,
           let passwordField = stackView.arrangedSubviews.first as? NSSecureTextField {
            let text = passwordField.stringValue
            passwordField.cell?.showsBorderOnlyWhileEditing = false
            passwordField.isSecureTextEntry = sender.state != .on
            passwordField.stringValue = text
        }
    }
    
    private func showAlert(message: String) {
        let alert = NSAlert()
        alert.messageText = "提示"
        alert.informativeText = message
        alert.addButton(withTitle: "确定")
        alert.runModal()
    }
    
    @objc func copyPassword(_ sender: Any?) {
        guard tableView.selectedRow >= 0, tableView.selectedRow < passwords.count else { return }
        let entry = passwords[tableView.selectedRow]
        
        PasswordStore.shared.authenticateUser(reason: "验证以复制密码") { [weak self] success, error in
            guard success else {
                self?.showAlert(message: "认证失败")
                return
            }
            
            DispatchQueue.main.async {
                NSPasteboard.general.clearContents()
                NSPasteboard.general.setString(entry.password, forType: .string)
                self?.showToast(message: "密码已复制到剪贴板")
            }
        }
    }
    
    @objc func copyUsername(_ sender: Any?) {
        guard tableView.selectedRow >= 0, tableView.selectedRow < passwords.count else { return }
        let entry = passwords[tableView.selectedRow]
        
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(entry.username, forType: .string)
        showToast(message: "用户名已复制到剪贴板")
    }
    
    private func showToast(message: String) {
        let toast = NSTextField(frame: NSRect(x: view.bounds.midX - 100, y: view.bounds.minY + 20, width: 200, height: 30))
        toast.stringValue = message
        toast.alignment = .center
        toast.backgroundColor = NSColor.darkGray
        toast.textColor = NSColor.white
        toast.isBezeled = false
        toast.isEditable = false
        toast.alphaValue = 0.9
        toast.wantsLayer = true
        toast.layer?.cornerRadius = 15
        
        view.addSubview(toast)
        
        NSAnimationContext.runAnimationGroup({ context in
            context.duration = 2.0
            toast.animator().alphaValue = 0
        }, completionHandler: {
            toast.removeFromSuperview()
        })
    }
}

extension ViewController: NSTableViewDelegate, NSTableViewDataSource {
    func numberOfRows(in tableView: NSTableView) -> Int {
        return isUnlocked ? passwords.count : 0
    }
    
    func tableView(_ tableView: NSTableView, viewFor tableColumn: NSTableColumn?, row: Int) -> NSView? {
        guard row < passwords.count else { return nil }
        let entry = passwords[row]
        
        let cellIdentifier = tableColumn?.identifier.rawValue ?? ""
        
        var text = ""
        switch cellIdentifier {
        case "title":
            text = entry.title
        case "username":
            text = entry.username
        case "password":
            text = "••••••••"
        default:
            break
        }
        
        let cell = NSTableCellView()
        let textField = NSTextField(labelWithString: text)
        textField.translatesAutoresizingMaskIntoConstraints = false
        cell.addSubview(textField)
        
        NSLayoutConstraint.activate([
            textField.leadingAnchor.constraint(equalTo: cell.leadingAnchor, constant: 5),
            textField.trailingAnchor.constraint(equalTo: cell.trailingAnchor, constant: -5),
            textField.centerYAnchor.constraint(equalTo: cell.centerYAnchor)
        ])
        
        cell.textField = textField
        return cell
    }
    
    func tableViewSelectionDidChange(_ notification: Notification) {
        updateUIState()
    }
}
