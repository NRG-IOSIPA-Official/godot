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
import Foundation
import UIKit

struct GodotSwiftUIViewController: UIViewControllerRepresentable {

	func makeUIViewController(context: Context) -> GDTViewController {
		fputs("NRG: makeUIViewController\n", stderr)
		let viewController = GDTViewController()
		GDTAppDelegateService.viewController = viewController
		return viewController
	}

	func updateUIViewController(_ uiViewController: GDTViewController, context: Context) {
		// NOOP
	}

}


// NRG Engine: SwiftUI shell (Stage 1). The Godot editor itself is
// unchanged; this home screen lists/creates projects and opens the
// editor fullscreen.
struct NRGProject: Identifiable {
	let id: String
	let name: String
	let path: String
}

struct NRGHomeView: View {
	@State private var projects: [NRGProject] = []
	@State private var showEditor = false
	@State private var newName = ""
	@State private var showCreate = false

	var projectsDir: URL {
		FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
			.appendingPathComponent("Projects")
	}

	func reload() {
		let fm = FileManager.default
		try? fm.createDirectory(at: projectsDir, withIntermediateDirectories: true)
		let items = (try? fm.contentsOfDirectory(at: projectsDir, includingPropertiesForKeys: nil)) ?? []
		projects = items.filter {
			fm.fileExists(atPath: $0.appendingPathComponent("project.godot").path)
		}.map { NRGProject(id: $0.path, name: $0.lastPathComponent, path: $0.path) }
			.sorted { $0.name < $1.name }
	}

	func open(_ project: NRGProject?) {
		if let project {
			UserDefaults.standard.set(project.path, forKey: "nrg_open_project")
		} else {
			UserDefaults.standard.removeObject(forKey: "nrg_open_project")
		}
		showEditor = true
	}

	func createProject() {
		let name = newName.trimmingCharacters(in: .whitespaces)
		guard !name.isEmpty else { return }
		let dir = projectsDir.appendingPathComponent(name)
		try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
		let config = """
		; Engine configuration file.
		; It's best edited using the editor UI and not directly.

		config_version=5

		[application]

		config/name="\(name)"
		config/features=PackedStringArray("4.7", "GL Compatibility")

		[rendering]

		renderer/rendering_method="gl_compatibility"
		renderer/rendering_method.mobile="gl_compatibility"
		"""
		try? config.write(to: dir.appendingPathComponent("project.godot"), atomically: true, encoding: .utf8)
		newName = ""
		showCreate = false
		reload()
		open(NRGProject(id: dir.path, name: name, path: dir.path))
	}

	var body: some View {
		if showEditor {
			GodotSwiftUIViewController().ignoresSafeArea()
		} else {
			NavigationStack {
				List {
					Section("Projects") {
						if projects.isEmpty {
							Text("No projects yet").foregroundStyle(.secondary)
						}
						ForEach(projects) { project in
							Button {
								open(project)
							} label: {
								Label(project.name, systemImage: "folder.fill")
							}
						}
					}
					Section {
						Button {
							open(nil)
						} label: {
							Label("Open Project Manager", systemImage: "square.grid.2x2")
						}
					}
				}
				.navigationTitle("NRG Engine")
				.toolbar {
					Button {
						showCreate = true
					} label: {
						Label("Create", systemImage: "plus")
					}
				}
				.alert("Create New Project", isPresented: $showCreate) {
					TextField("Project Name", text: $newName)
					Button("Cancel", role: .cancel) {}
					Button("Create") { createProject() }
				}
				.onAppear { reload() }
			}
		}
	}
}

@main
struct SwiftUIApp: App {
	@UIApplicationDelegateAdaptor(GDTApplicationDelegate.self) var appDelegate

	var body: some Scene {
		let _ = fputs("NRG: SwiftUI body\n", stderr)
		WindowGroup {
			NRGHomeView()
		}
	}
}
