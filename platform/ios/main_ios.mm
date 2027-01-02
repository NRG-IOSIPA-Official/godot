/**************************************************************************/
/*  main_ios.mm                                                           */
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

#import "os_ios.h"

#include "core/profiling/profiling.h"
#import "drivers/apple_embedded/godot_app_delegate_apple_embedded.h"
#import "drivers/apple_embedded/main_utilities.h"
#include "main/main.h"

#import <UIKit/UIKit.h>

#include <cstdio>
#include <csignal>
#include <execinfo.h>
#include <unistd.h>

static OS_IOS *os = nullptr;

// NRG Engine: minimal crash diagnostics to stderr (captured to
// Documents/nrg-engine.log below) so relaunch failures are visible
// from the Files app.
static void nrg_signal_handler(int sig) {
	fprintf(stderr, "NRG: SIGNAL %d\n", sig);
	void *frames[64];
	int n = backtrace(frames, 64);
	backtrace_symbols_fd(frames, n, STDERR_FILENO);
	fflush(stderr);
	_exit(128 + sig);
}

int apple_embedded_main(int argc, char **argv) {
	// NRG Engine: capture stdout/stderr to Documents/nrg-engine.log
	// and ensure Documents/Projects exists for the Project Manager.
	{
		NSArray *paths = NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES);
		if (paths.firstObject) {
			NSString *projects_dir = [paths.firstObject stringByAppendingPathComponent:@"Projects"];
			[[NSFileManager defaultManager] createDirectoryAtPath:projects_dir withIntermediateDirectories:YES attributes:nil error:nil];
			NSString *log_path = [paths.firstObject stringByAppendingPathComponent:@"nrg-engine.log"];
			FILE *log_file = fopen([log_path UTF8String], "a");
			if (log_file) {
				dup2(fileno(log_file), STDOUT_FILENO);
				dup2(fileno(log_file), STDERR_FILENO);
				setvbuf(stdout, nullptr, _IOLBF, 0);
				setvbuf(stderr, nullptr, _IOLBF, 0);
				fprintf(stderr, "NRG Engine: apple_embedded_main start\n");
				signal(SIGSEGV, nrg_signal_handler);
				signal(SIGABRT, nrg_signal_handler);
				signal(SIGBUS, nrg_signal_handler);
				signal(SIGILL, nrg_signal_handler);
				fflush(stderr);
			}
		}
	}
#if defined(VULKAN_ENABLED)
	//MoltenVK - enable full component swizzling support
	setenv("MVK_CONFIG_FULL_IMAGE_VIEW_SWIZZLE", "1", 1);
#endif

	change_to_launch_dir(argv);

	os = new OS_IOS();

	// We must override main when testing is enabled
	TEST_MAIN_OVERRIDE

	char *fargv[64];
	argc = process_args(argc, argv, fargv);

	godot_init_profiler();

	Error err = Main::setup(fargv[0], argc - 1, &fargv[1], false);

	if (err != OK) {
		if (err == ERR_HELP) { // Returned by --help and --version, so success.
			return EXIT_SUCCESS;
		}
		return EXIT_FAILURE;
	}

	os->initialize_modules();

	return os->get_exit_code();
}

void apple_embedded_finish() {
	Main::cleanup();
	godot_cleanup_profiler();
	delete os;
}

// NRG Engine: tear the current Godot instance down and set it up again
// in the same process with new arguments (Project Manager <-> Editor,
// Play, restart). Returns false if setup fails; the caller then keeps
// the app alive on a dead view rather than crashing, and the user can
// force-quit. The OS object and the UIKit view/layer persist.
bool apple_embedded_relaunch(const List<String> &p_args) {
	// NRG relaunch: classify target for diagnostics.
	const char *nrg_target = "game";
	for (const String &arg : p_args) {
		if (arg == "--editor") {
			nrg_target = "editor";
		} else if (arg == "--project-manager") {
			nrg_target = "project_manager";
		}
	}
	fprintf(stderr, "NRG: relaunch start target=%s args=%d\n", nrg_target, p_args.size());
	for (const String &arg : p_args) {
		fprintf(stderr, "NRG: relaunch arg: %s\n", arg.utf8().get_data());
	}
	fflush(stderr);
	// Capture before cleanup() clears it.
	String exec_path = OS::get_singleton()->get_executable_path();
	Main::cleanup();

	// Build a C argv: argv[0] is the executable path placeholder.
	if (exec_path.is_empty()) {
		exec_path = "NRG Engine";
	}
	Vector<CharString> storage;
	storage.push_back(exec_path.utf8());
	for (const String &arg : p_args) {
		storage.push_back(arg.utf8());
	}
	Vector<char *> argv;
	for (int i = 0; i < storage.size(); i++) {
		argv.push_back((char *)storage[i].get_data());
	}
	argv.push_back(nullptr);

	fprintf(stderr, "NRG: relaunch cleanup done, setup start\n");
	fflush(stderr);
	Error err = Main::setup(argv[0], storage.size() - 1, argv.ptrw() + 1, false);
	if (err != OK) {
		fprintf(stderr, "NRG: relaunch setup failed err=%d\n", (int)err);
		fflush(stderr);
		ERR_PRINT("NRG Engine: relaunch setup failed.");
		return false;
	}
	fprintf(stderr, "NRG: relaunch setup ok\n");
	fflush(stderr);
	os->initialize_modules();
	err = Main::setup2();
	if (err != OK) {
		fprintf(stderr, "NRG: relaunch setup2 failed err=%d\n", (int)err);
		fflush(stderr);
		return false;
	}
	fprintf(stderr, "NRG: relaunch setup2 ok, start\n");
	fflush(stderr);
	os->start();
	fprintf(stderr, "NRG: relaunch start done\n");
	fflush(stderr);
	return true;
}
