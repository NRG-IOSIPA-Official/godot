/**************************************************************************/
/*  app.swift                                                             */
/**************************************************************************/
/*                         This file is part of:                          */
/*                             GODOT ENGINE                               */
/*                        https://godotengine.org                         */
/**************************************************************************/
/* Copyright (c) 2014-present Godot Engine contributors (see AUTHORS.md). */
/* Copyright (c) 2007-2014 Juan Linietsky, Ariel Manzur.                  */
/*                                                                        */
/* Permission is hereby granted, free of charge, to any person obtaining  */
/* a copy of this software and associated documentation files (the        */
/* "Software"), to deal in the Software without restriction, including    */
/* without limitation the rights to use, copy, modify, merge, publish,    */
/* distribute, sublicense, and/or sell copies of the Software, and to     */
/* permit persons to whom the Software is furnished to do so, subject to  */
/* the following conditions:                                              */
/*                                                                        */
/* The above copyright notice and this permission notice shall be         */
/* included in all copies or substantial portions of the Software.        */
/*                                                                        */
/* THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND,        */
/* EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF     */
/* MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. */
/* IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY   */
/* CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT,   */
/* TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE      */
/* SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE.                 */
/**************************************************************************/

import SwiftUI
import UIKit



// NRG Engine UI (Stage UI-first): iCodeX-style dark home + NGI splash.
// Engine/editor core unchanged; UI replaced piece by piece.
final class NRGHomeViewController: UITableViewController {
	override var supportedInterfaceOrientations: UIInterfaceOrientationMask { .landscapeRight }
	override var prefersStatusBarHidden: Bool { true }
	var projects: [(name: String, path: String)] = []
	var allProjects: [(name: String, path: String)] = []
	var searchText = ""
	var projectsDir: URL {
		FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
			.appendingPathComponent("Projects")
	}

	override func viewDidLoad() {
		super.viewDidLoad()
		title = "NRG Engine"
		overrideUserInterfaceStyle = .dark
		tableView.backgroundColor = UIColor(red: 0.04, green: 0.05, blue: 0.10, alpha: 1)
		navigationController?.navigationBar.prefersLargeTitles = true
		navigationItem.rightBarButtonItems = [
			UIBarButtonItem(barButtonSystemItem: .add, target: self, action: #selector(createTapped)),
			UIBarButtonItem(image: UIImage(systemName: "square.and.arrow.down"),
				style: .plain, target: self, action: #selector(importTapped))]
		let search = UISearchController(searchResultsController: nil)
		search.searchResultsUpdater = self
		search.obscuresBackgroundDuringPresentation = false
		search.searchBar.placeholder = "Search projects"
		navigationItem.searchController = search
		// Xogot-style hero header (NRG branding).
		let hero = UIView(frame: CGRect(x: 0, y: 0, width: view.bounds.width, height: 280))
		hero.backgroundColor = UIColor(red: 0.10, green: 0.11, blue: 0.16, alpha: 1)
		let heroTitle = UILabel()
		heroTitle.text = "NRG Engine"
		heroTitle.textColor = .white
		heroTitle.font = .boldSystemFont(ofSize: 48)
		heroTitle.textAlignment = .center
		let createBtn = UIButton(type: .system)
		createBtn.setTitle("Create Game", for: .normal)
		createBtn.setTitleColor(.white, for: .normal)
		createBtn.titleLabel?.font = .boldSystemFont(ofSize: 17)
		createBtn.backgroundColor = UIColor(red: 0.25, green: 0.55, blue: 1.0, alpha: 1)
		createBtn.layer.cornerRadius = 24
		createBtn.addTarget(self, action: #selector(createTapped), for: .touchUpInside)
		let tabs = UISegmentedControl(items: ["Projects", "Asset Store", "Remote", "About"])
		tabs.selectedSegmentIndex = 0
		tabs.selectedSegmentTintColor = UIColor(red: 0.25, green: 0.55, blue: 1.0, alpha: 1)
		tabs.addTarget(self, action: #selector(tabChanged(_:)), for: .valueChanged)
		let assetBtn = UIButton(type: .system)
		assetBtn.setTitle("Asset Store", for: .normal)
		assetBtn.setTitleColor(.white, for: .normal)
		assetBtn.titleLabel?.font = .boldSystemFont(ofSize: 17)
		assetBtn.backgroundColor = UIColor(red: 0.16, green: 0.18, blue: 0.26, alpha: 1)
		assetBtn.layer.cornerRadius = 24
		assetBtn.addTarget(self, action: #selector(assetTapped), for: .touchUpInside)
		let buttonRow = UIStackView(arrangedSubviews: [createBtn, assetBtn])
		buttonRow.axis = .horizontal
		buttonRow.spacing = 14
		let heroStack = UIStackView(arrangedSubviews: [heroTitle, buttonRow, tabs])
		heroStack.axis = .vertical
		heroStack.spacing = 18
		heroStack.alignment = .center
		heroStack.translatesAutoresizingMaskIntoConstraints = false
		hero.addSubview(heroStack)
		NSLayoutConstraint.activate([
			heroStack.centerXAnchor.constraint(equalTo: hero.centerXAnchor),
			heroStack.centerYAnchor.constraint(equalTo: hero.centerYAnchor),
			createBtn.widthAnchor.constraint(equalToConstant: 220),
			createBtn.heightAnchor.constraint(equalToConstant: 48),
			assetBtn.widthAnchor.constraint(equalToConstant: 220),
			assetBtn.heightAnchor.constraint(equalToConstant: 48)])
		tableView.tableHeaderView = hero
		reload()
		showSplash()
	}
	func showSplash() {
		let splash = UIView(frame: view.bounds)
		splash.backgroundColor = UIColor(red: 0.04, green: 0.05, blue: 0.10, alpha: 1)
		splash.autoresizingMask = [.flexibleWidth, .flexibleHeight]
		let t = UILabel(); t.text = "NRG Engine"; t.textColor = .white
		t.font = .boldSystemFont(ofSize: 40); t.textAlignment = .center
		let sub = UILabel(); sub.text = "Developer by NGI Studio"
		sub.textColor = UIColor(white: 0.75, alpha: 1); sub.font = .systemFont(ofSize: 17)
		sub.textAlignment = .center
		let stack = UIStackView(arrangedSubviews: [t, sub])
		stack.axis = .vertical; stack.spacing = 10
		stack.translatesAutoresizingMaskIntoConstraints = false
		splash.addSubview(stack)
		NSLayoutConstraint.activate([
			stack.centerXAnchor.constraint(equalTo: splash.centerXAnchor),
			stack.centerYAnchor.constraint(equalTo: splash.centerYAnchor)])
		view.addSubview(splash)
		DispatchQueue.main.asyncAfter(deadline: .now() + 1.6) {
			UIView.animate(withDuration: 0.4, animations: { splash.alpha = 0 }) { _ in
				splash.removeFromSuperview()
			}
		}
	}
	func reload() {
		let fm = FileManager.default
		try? fm.createDirectory(at: projectsDir, withIntermediateDirectories: true)
		let items = (try? fm.contentsOfDirectory(at: projectsDir, includingPropertiesForKeys: nil)) ?? []
		allProjects = items.filter {
			fm.fileExists(atPath: $0.appendingPathComponent("project.godot").path)
		}.map { (name: $0.lastPathComponent, path: $0.path) }.sorted { $0.name < $1.name }
		projects = searchText.isEmpty ? allProjects : allProjects.filter { $0.name.localizedCaseInsensitiveContains(searchText) }
		tableView.reloadData()
	}
	func openEditor(projectPath: String?) {
		if let projectPath {
			UserDefaults.standard.set(projectPath, forKey: "nrg_open_project")
		} else {
			UserDefaults.standard.removeObject(forKey: "nrg_open_project")
		}
		let godot = GDTViewController()
		GDTAppDelegateService.viewController = godot
		godot.modalPresentationStyle = .fullScreen
		present(godot, animated: false)
	}
	@objc func assetTapped() { openEditor(projectPath: nil) }
	@objc func tabChanged(_ sender: UISegmentedControl) {
		switch sender.selectedSegmentIndex {
		case 1: openEditor(projectPath: nil)
		case 2:
			let alert = UIAlertController(title: "Remote", message: "Remote debugging နောက်အဆင့်မှာ ပါမယ်", preferredStyle: .alert)
			alert.addAction(UIAlertAction(title: "OK", style: .default))
			present(alert, animated: true)
		case 3:
			let alert = UIAlertController(title: "NRG Engine", message: "Developer by NGI Studio\nBuilt on Godot Engine (MIT)", preferredStyle: .alert)
			alert.addAction(UIAlertAction(title: "OK", style: .default))
			present(alert, animated: true)
		default: break
		}
		sender.selectedSegmentIndex = 0
	}
	@objc func createTapped() {
		let alert = UIAlertController(title: "Create New Project", message: nil, preferredStyle: .alert)
		alert.addTextField { $0.placeholder = "Project Name" }
		alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
		alert.addAction(UIAlertAction(title: "Create", style: .default) { _ in
			let name = (alert.textFields?.first?.text ?? "").trimmingCharacters(in: .whitespaces)
			guard !name.isEmpty else { return }
			let dir = self.projectsDir.appendingPathComponent(name)
			try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
			let config = """
			config_version=5

			[application]

			config/name="\(name)"
			config/features=PackedStringArray("4.7", "GL Compatibility")

			[rendering]

			renderer/rendering_method="gl_compatibility"
			renderer/rendering_method.mobile="gl_compatibility"
			"""
			try? config.write(to: dir.appendingPathComponent("project.godot"), atomically: true, encoding: .utf8)
			self.reload()
			self.openEditor(projectPath: dir.path)
		})
		present(alert, animated: true)
	}
	override func numberOfSections(in tableView: UITableView) -> Int { 1 }
	override func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
		section == 0 ? "Projects" : nil
	}
	override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
		section == 0 ? max(projects.count, 1) : 1
	}
	override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
		let cell = UITableViewCell(style: .subtitle, reuseIdentifier: nil)
		cell.backgroundColor = UIColor(red: 0.09, green: 0.11, blue: 0.18, alpha: 1)
		cell.textLabel?.textColor = .white
		cell.detailTextLabel?.textColor = UIColor(white: 0.65, alpha: 1)
		cell.tintColor = UIColor(red: 0.25, green: 0.55, blue: 1.0, alpha: 1)
		if indexPath.section == 1 {
			cell.textLabel?.text = "Open Project Manager"
			cell.imageView?.image = UIImage(systemName: "square.grid.2x2")
		} else if projects.isEmpty {
			cell.textLabel?.text = "No projects yet"
			cell.selectionStyle = .none
		} else {
			cell.textLabel?.text = projects[indexPath.row].name
			cell.detailTextLabel?.text = "Game Project"
			cell.imageView?.image = UIImage(systemName: "folder.fill")
			cell.accessoryType = .disclosureIndicator
		}
		return cell
	}
	@objc func importTapped() {
		let picker = UIDocumentPickerViewController(forOpeningContentTypes: [.folder, .zip])
		picker.delegate = self
		present(picker, animated: true)
	}
	override func tableView(_ tableView: UITableView,
		contextMenuConfigurationForRowAt indexPath: IndexPath,
		point: CGPoint) -> UIContextMenuConfiguration? {
		guard !projects.isEmpty, indexPath.section == 0 else { return nil }
		let project = projects[indexPath.row]
		return UIContextMenuConfiguration(identifier: nil, previewProvider: nil) { _ in
			let rename = UIAction(title: "Rename", image: UIImage(systemName: "pencil")) { _ in
				let alert = UIAlertController(title: "Rename Project", message: nil, preferredStyle: .alert)
				alert.addTextField { $0.text = project.name }
				alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
				alert.addAction(UIAlertAction(title: "Rename", style: .default) { _ in
					let name = (alert.textFields?.first?.text ?? "").trimmingCharacters(in: .whitespaces)
					guard !name.isEmpty else { return }
					let dest = self.projectsDir.appendingPathComponent(name)
					try? FileManager.default.moveItem(atPath: project.path, toPath: dest.path)
					self.reload()
				})
				self.present(alert, animated: true)
			}
			let duplicate = UIAction(title: "Duplicate", image: UIImage(systemName: "doc.on.doc")) { _ in
				let dest = self.projectsDir.appendingPathComponent(project.name + " Copy")
				try? FileManager.default.copyItem(atPath: project.path, toPath: dest.path)
				self.reload()
			}
			let delete = UIAction(title: "Delete", image: UIImage(systemName: "trash"),
				attributes: .destructive) { _ in
				try? FileManager.default.removeItem(atPath: project.path)
				self.reload()
			}
			return UIMenu(children: [rename, duplicate, delete])
		}
	}
	override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
		tableView.deselectRow(at: indexPath, animated: true)
		if indexPath.section == 1 {
			openEditor(projectPath: nil)
		} else if !projects.isEmpty {
			openEditor(projectPath: projects[indexPath.row].path)
		}
	}
}

extension NRGHomeViewController: UISearchResultsUpdating, UIDocumentPickerDelegate {
	func updateSearchResults(for searchController: UISearchController) {
		searchText = searchController.searchBar.text ?? ""
		reload()
	}
	func documentPicker(_ controller: UIDocumentPickerViewController,
		didPickDocumentsAt urls: [URL]) {
		guard let url = urls.first else { return }
		let dest = projectsDir.appendingPathComponent(url.lastPathComponent)
		let scoped = url.startAccessingSecurityScopedResource()
		try? FileManager.default.copyItem(at: url, to: dest)
		if scoped { url.stopAccessingSecurityScopedResource() }
		reload()
	}
}

struct GodotSwiftUIViewController: UIViewControllerRepresentable {
	func makeUIViewController(context: Context) -> GDTViewController {
		let viewController = GDTViewController()
		GDTAppDelegateService.viewController = viewController
		return viewController
	}
	func updateUIViewController(_ uiViewController: GDTViewController, context: Context) {}
}

struct NRGHomeView: UIViewControllerRepresentable {
	func makeUIViewController(context: Context) -> UINavigationController {
		UINavigationController(rootViewController: NRGHomeViewController(style: .insetGrouped))
	}
	func updateUIViewController(_ uiViewController: UINavigationController, context: Context) {}
}

@main
struct SwiftUIApp: App {
	@UIApplicationDelegateAdaptor(GDTApplicationDelegate.self) var appDelegate
	var body: some Scene {
		WindowGroup {
			NRGHomeView()
				.ignoresSafeArea()
		}
	}
}
