# cmake/configure_target.cmake
# Per-target build configuration for first-party targets (MyLib, MyApp, examples): precompiled
# headers, unity build, optional profiler links, clang-tidy.
#
# Call configure_target(<target>) AFTER the target and its link libraries are defined.
#
# Depends on:
#   cmake/analyzers.cmake         — provides CLANG_TIDY_EXE
#   cmake/profiler.cmake          — provides project_tracy_profile / project_perfetto_profile targets

function(configure_target target)
  # Clang-tidy — applied here so it lints only first-party production targets you opt in by
  # calling configure_target(). Tests and third-party FetchContent code are never tidied
  # (test code legitimately breaks many rules; deps are not ours to lint).
  if(ENABLE_CLANG_TIDY AND CLANG_TIDY_EXE)
    set(_tidy_cmd "${CLANG_TIDY_EXE}")
    if(MSVC)
      # clang-tidy in cl driver mode drops the /EHsc from the compile command and then rejects
      # every try/catch as "exceptions disabled".
      list(APPEND _tidy_cmd "--extra-arg=/EHsc")
    endif()
    set_target_properties(${target} PROPERTIES CXX_CLANG_TIDY "${_tidy_cmd}")
    message(STATUS "Clang-Tidy enabled for ${target}")
  endif()

  # Precompiled headers — TUNE this list to the heavy headers you include everywhere.
  if(ENABLE_PCH)
    target_precompile_headers(
      ${target}
      PRIVATE
      <filesystem>
      <string>
      <string_view>
      <vector>
      <memory>
      <utility>)
    message(STATUS "PCH enabled for ${target}")
  endif()

  # Unity / jumbo build — only meaningful once the target has several .cpp files.
  if(ENABLE_UNITY_BUILD)
    set_target_properties(${target} PROPERTIES UNITY_BUILD ON)
    message(STATUS "Unity build enabled for ${target}")
  endif()

  # libFuzzer coverage feedback from inside first-party libraries a fuzz target links
  # (cmake/fuzzing.cmake). Executables don't need it.
  if(ENABLE_FUZZING)
    get_target_property(_type ${target} TYPE)
    if(_type MATCHES "_LIBRARY$")
      target_compile_options(${target} PRIVATE -fsanitize=fuzzer-no-link)
    endif()
  endif()

  # Optional profiler interface targets (created by cmake/profiler.cmake when enabled).
  # BUILD_INTERFACE keeps these build-only helpers out of an installed STATIC MyLib's export set.
  if(TARGET project_tracy_profile)
    target_link_libraries(${target} PRIVATE $<BUILD_INTERFACE:project_tracy_profile>)
  endif()
  if(TARGET project_perfetto_profile)
    target_link_libraries(${target} PRIVATE $<BUILD_INTERFACE:project_perfetto_profile>)
  endif()
endfunction()
