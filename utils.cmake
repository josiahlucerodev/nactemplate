include(ProcessorCount)

function(check_if_is_root
		is_root)

	if(CMAKE_SOURCE_DIR STREQUAL CMAKE_CURRENT_SOURCE_DIR)
		set(${is_root} TRUE PARENT_SCOPE)
	else()
		set(${is_root} FALSE PARENT_SCOPE)
	endif()

endfunction()

function(test_for_emscripten_compiler
	test_output)
	if(CMAKE_CXX_COMPILER MATCHES "/em\\+\\+")
		set(${test_output} TRUE PARENT_SCOPE)
	else()
		set(${test_output} FALSE PARENT_SCOPE)
	endif()
endfunction()


function(exe_emscripten_setup
	target_name
	html_output)
	test_for_emscripten_compiler(is_emscripten)
	if(is_emscripten AND html_output)
		set_target_properties(${target_name} PROPERTIES SUFFIX ".html")
	endif()
endfunction()

function(set_standard_output target_name)
    set_target_properties(${target_name}
        PROPERTIES
        ARCHIVE_OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/lib"
        LIBRARY_OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/lib"
        RUNTIME_OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/bin"
    )
endfunction()

function(set_standard_output_sub target_name sub_dir)
    set_target_properties(${target_name}
        PROPERTIES
        ARCHIVE_OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/lib/${sub_dir}"
        LIBRARY_OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/lib/${sub_dir}"
        RUNTIME_OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/bin/${sub_dir}"
    )
endfunction()

function(configure_parallel_testing)
    ProcessorCount(N)

    if(N EQUAL 0)
        message(WARNING "Could not detect number of processors, defaulting to 1")
        set(N 1)
    endif()

    set(CTEST_PARALLEL_LEVEL ${N} CACHE INTERNAL "Number of processors to use for testing")

    message(STATUS "Configuring tests to run on ${CTEST_PARALLEL_LEVEL} logical processors")
endfunction()

function(set_global_unity_build)
	set(CMAKE_UNITY_BUILD ON CACHE)
endfunction()

function(global_static_cpp_crt)
	if(MSVC)
        if(CMAKE_BUILD_TYPE STREQUAL "Debug")
            set(CMAKE_MSVC_RUNTIME_LIBRARY "MultiThreadedDebug" CACHE STRING "" FORCE)
        else()
            set(CMAKE_MSVC_RUNTIME_LIBRARY "MultiThreaded" CACHE STRING "" FORCE)
        endif()
	elseif(CMAKE_CXX_COMPILER_ID MATCHES ".*Clang")
		# n/a
	elseif(CMAKE_CXX_COMPILER_ID MATCHES ".*GNU")
		# n/a
	elseif (EMSCRIPTEN)
        # n/a
	else()
		message("nactemplate: unable to enable static cpp crt")
	endif()
    message("nactemplate: unable to enable static cpp crt")
endfunction()

function(target_static_cpp_crt target_name)
	if(MSVC)
        if(CMAKE_BUILD_TYPE STREQUAL "Debug")
            set_property(TARGET ${target_name} PROPERTY
                CMAKE_MSVC_RUNTIME_LIBRARY "MultiThreadedDebug")
        else()
            set_property(TARGET ${target_name} PROPERTY
                CMAKE_MSVC_RUNTIME_LIBRARY "MultiThreaded")
        endif()
	elseif(CMAKE_CXX_COMPILER_ID MATCHES ".*Clang")
		# n/a
	elseif(CMAKE_CXX_COMPILER_ID MATCHES ".*GNU")
		# n/a
	elseif (EMSCRIPTEN)
        # n/a
	else()
		message("nactemplate: unable to enable static cpp crt")
	endif()
endfunction()

function(target_optimize_build_size target_name)
    if(MSVC)
		target_compile_options(${target_name} PRIVATE
            /Gy # function-level linking
            /Gw # data-level linking
        )
		target_link_options(${target_name} PRIVATE
            /OPT:REF # remove unused code
            /OPT:ICF # fold identical functions
        )
	elseif(CMAKE_CXX_COMPILER_ID MATCHES ".*Clang")
		target_compile_options(${target_name} PRIVATE
            -ffunction-sections
            -fdata-sections
        )

        target_link_options(${target_name} PRIVATE
            -Wl,
			--gc-sections   # remove unused sections
        )

        # Strip symbols in Release
        if (CMAKE_BUILD_TYPE STREQUAL "Release")
            target_link_options(${target_name} PRIVATE -s)
        endif()
	elseif(CMAKE_CXX_COMPILER_ID MATCHES ".*GNU")
        target_compile_options(${target_name} PRIVATE
            -ffunction-sections
            -fdata-sections
        )

        target_link_options(${target_name} PRIVATE
            -Wl,
			--gc-sections   # remove unused sections
        )

        # Strip symbols in Release
        if (CMAKE_BUILD_TYPE STREQUAL "Release")
            target_link_options(${target_name} PRIVATE -s)
        endif()
	elseif (EMSCRIPTEN)
        target_compile_options(${target_name} PRIVATE
            -ffunction-sections
            -fdata-sections
        )

        target_link_options(${target_name} PRIVATE
            -Wl,
			--gc-sections   # remove unused sections
        )
	else()
		message("nactemplate: unable to optimize target build size")
	endif()
endfunction()

function(add_clang_format_targets PREFIX TARGET_NAME)
    string(TOUPPER "${PREFIX}" PREFIX_UPPER)

    if(NOT ${PREFIX_UPPER}_ENABLE_FORMAT)
        return()
    endif()

    find_program(CLANG_FORMAT_EXECUTABLE NAMES clang-format)

    if(NOT CLANG_FORMAT_EXECUTABLE)
        message(WARNING "${PREFIX}: clang-format not found")
        return()
    endif()

    set(FORMAT_FILES ${ARGN})

    if(NOT FORMAT_FILES)
        message(WARNING "${PREFIX}: no format files")
        return()
    endif()

    list(REMOVE_DUPLICATES FORMAT_FILES)

    if(NOT TARGET ${PREFIX}-format)
        add_custom_target(${PREFIX}-format)
    endif()

    if(NOT TARGET ${PREFIX}-format-check)
        add_custom_target(${PREFIX}-format-check)
    endif()

    add_custom_target(${PREFIX}-${TARGET_NAME}-format
        COMMAND "${CLANG_FORMAT_EXECUTABLE}"
            -i --style=file ${FORMAT_FILES}
        WORKING_DIRECTORY "${CMAKE_CURRENT_SOURCE_DIR}"
        COMMENT "${PREFIX}: formatting ${TARGET_NAME}"
        VERBATIM
    )

    add_custom_target(${PREFIX}-${TARGET_NAME}-format-check
        COMMAND "${CLANG_FORMAT_EXECUTABLE}"
            --dry-run --Werror --style=file ${FORMAT_FILES}
        WORKING_DIRECTORY "${CMAKE_CURRENT_SOURCE_DIR}"
        COMMENT "${PREFIX}: checking formatting for ${TARGET_NAME}"
        VERBATIM
    )

    add_dependencies(${PREFIX}-format ${PREFIX}-${TARGET_NAME}-format)
    add_dependencies(${PREFIX}-format-check ${PREFIX}-${TARGET_NAME}-format-check)
    #add_dependencies(${TARGET_NAME} ${PREFIX}-${TARGET_NAME}-format)
endfunction()