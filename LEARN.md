# Learn with this repo

How to use it: go through the steps in order. Read the files listed for a step, do its exercise, then go to the next one.

## Step 1: A tested library and a thin app with CMake

**What you learn:**

- Targets in modern CMake: a library and an executable, linked with `PUBLIC` and `PRIVATE` so each gets only what it needs.
- CMake presets: one named configuration per compiler and build type, instead of long command lines.
- Options with defaults that a preset, a local file or `-D` can override.
- A dependency from a package manager (`fmt` from vcpkg or Conan), found with `find_package`.
- Unit tests with GoogleTest, and a mock that replaces a dependency through an interface.

**Read these files, in this order:**

1. `CMakeLists.txt`: the order of things. Options and the package manager come before `project()`, then the build modules, then the targets.
2. `project_options.cmake` and `project_options.local.cmake.example`: every option with its default, and how a gitignored local file overrides them.
3. `CMakePresets.json`: how `clang-cl-debug` or `clang-linux-debug` is built from small base presets, and where the build and the binaries go.
4. `vcpkg.json` and `project_dependencies.cmake`: `fmt` declared once for the package manager and found once for CMake.
5. `src/core/CMakeLists.txt`: the `MyLib` target, its public headers as a file set, the generated `mylib_export.h`, and why `fmt` is `PRIVATE`.
6. `include/MyLib/greeter.hpp` and `src/core/greeter.cpp`: the `IClock` interface, the real `SystemClock`, and what `MYLIB_EXPORT` marks.
7. `src/app/main.cpp` and `src/app/CMakeLists.txt`: the app is only `main()`, and all the logic stays in the library where tests can reach it.
8. `test/CMakeLists.txt` and `test/test_greeter.cpp`: GoogleTest fetched at configure time, tests registered with `ctest`, and a mock clock so the date is fixed.

**Run it:**

Windows, with LLVM and the Visual Studio C++ workload installed:

```sh
cmake --preset clang-cl-debug -D BUILD_TESTING=ON
cmake --build --preset clang-cl-debug
ctest --preset test-clang-cl-debug
bin/clang-cl/MyApp
```

Linux: use `clang-linux-debug`, `test-clang-linux-debug` and `bin/clang/MyApp` instead. Run `cmake --list-presets` to see the presets for your system. If you have a `project_options.local.cmake`, its settings apply on top of the preset.

**Exercise:** Add a small `temperature` module to the library: `include/MyLib/temperature.hpp` with `celsius_to_fahrenheit(double)` and `fahrenheit_to_celsius(double)`, and `src/core/temperature.cpp` with the code. Register both files in `src/core/CMakeLists.txt`, add `test/test_temperature.cpp` to the `unit_tests` target, and print one conversion from `main.cpp`. You know it works when the build passes, `ctest` lists your new tests and they pass, and `MyApp` prints the conversion. Then configure a second build with the library as a DLL (`cmake --preset clang-cl-debug -B build/shared -D BUILD_TESTING=ON -D BUILD_LIB_SHARED=ON`, then `cmake --build build/shared`). Remove `MYLIB_EXPORT` from one of your functions and watch the link fail, which shows what the export macro is for.

**Going further:**

- CMake presets: https://cmake.org/cmake/help/latest/manual/cmake-presets.7.html
- gMock for beginners: https://google.github.io/googletest/gmock_for_dummies.html

## Step 2: One pinned formatter version

**What you learn:**

- Two versions of a formatter can lay out the same code differently. If each developer uses their own, files change back and forth in commits that say nothing.
- Pin one version in every place that formats: the pre-commit hook, CI and the CMake targets.
- Why a wrong version must stop with a message. A tool that rewrites files anyway hides the problem in a diff that looks like work.
- `find_program` with a `VALIDATOR`, so CMake skips a wrong version on the PATH and takes the right one further on.
- A CMake script (`cmake -P`) as a build step that works the same on each system.

**Read these files, in this order:**

1. `.pre-commit-config.yaml`: the `mirrors-clang-format` hook with `rev: v21.1.8`. This is the pin that runs on each commit.
2. `scripts/setup-ubuntu.sh`: `CLANG_VERSION` 21, used by CI and the dev container.
3. `cmake/format.cmake`: `CLANG_FORMAT_REQUIRED_MAJOR`, the validator, and the two `find_program` calls. The second one takes any version, so that the targets exist and can explain the problem.
4. `cmake/check_clang_format_version.cmake`: the check that runs before `format` and `format-check`.

**Run it:**

```sh
python -m pip install clang-format==21.1.8 pre-commit
cmake --preset clang-cl-debug
cmake --build --preset clang-cl-debug --target format-check
```

On Linux, use `clang-linux-debug`. If an older build folder still holds another clang-format, add `-D CLANG_FORMAT_EXE=<path>` to the first `cmake` command once.

**Exercise:** Make the check stricter, so that it compares the full version 21.1.8 and not only the major number. Change `cmake/format.cmake` and `cmake/check_clang_format_version.cmake`. You know it works when `format-check` still passes with 21.1.8, and when `-D CLANG_FORMAT_EXE=<path to another version>` makes both targets stop with your message while `git status` shows no changed file. Then decide which of the two you would keep in a team where some people get clang-format from their Linux distribution.

**Going further:**

- ClangFormat: https://clang.llvm.org/docs/ClangFormat.html
- pre-commit: https://pre-commit.com
