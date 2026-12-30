# Adds the FATE tests of cropdetect_vulkan and cropdetect_cuda to an FFmpeg
# checkout. Safe to run again.
# Usage: cmake -DSOURCE_DIR=<ffmpeg> [-DPATCH=<patch>] -P <this file>
# PATCH defaults to the patch of the same name next to this file.

if(NOT PATCH)
    string(REGEX REPLACE "\\.cmake$" ".patch" PATCH "${CMAKE_CURRENT_LIST_FILE}")
endif()

set(new_files
    tests/fate/cropdetect-hw.mak
    tests/filtergraphs/cropdetect-limit-command
    tests/ref/fate/filter-cropdetect-limit-command
    tests/ref/fate/filter-cropdetect-nv12
    tests/ref/fate/filter-cropdetect-outliers
    tests/ref/fate/filter-cropdetect-p010
    tests/ref/fate/filter-cropdetect-yuv420p
    tests/ref/fate/filter-cropdetect-yuv444p10
)

set(include_options "")
foreach(file IN LISTS new_files)
    file(REMOVE "${SOURCE_DIR}/${file}")
    list(APPEND include_options "--include=${file}")
endforeach()
execute_process(
    COMMAND git -C "${SOURCE_DIR}" apply ${include_options} "${PATCH}"
    COMMAND_ERROR_IS_FATAL ANY
)
foreach(file IN LISTS new_files)
    if(NOT EXISTS "${SOURCE_DIR}/${file}")
        message(FATAL_ERROR "${PATCH} does not create ${file}")
    endif()
endforeach()

# The include line is inserted by anchor, as its hunk breaks whenever FFmpeg
# changes a neighbouring line: <line> goes after the only line of <file>
# that starts with <anchor>.
function(insert_after file anchor line)
    file(READ "${SOURCE_DIR}/${file}" content)
    string(FIND "${content}" "\n${line}\n" existing_position)
    if(NOT existing_position EQUAL -1)
        return()
    endif()

    string(FIND "${content}" "\n${anchor}" first_position)
    string(FIND "${content}" "\n${anchor}" last_position REVERSE)
    if(first_position EQUAL -1)
        message(FATAL_ERROR "${file}: no line starts with ${anchor}")
    elseif(NOT first_position EQUAL last_position)
        message(FATAL_ERROR "${file}: more than one line starts with ${anchor}")
    endif()

    math(EXPR anchor_start "${first_position} + 1")
    string(SUBSTRING "${content}" ${anchor_start} -1 content_from_anchor)
    string(FIND "${content_from_anchor}" "\n" anchor_line_length)
    math(EXPR insert_at "${anchor_start} + ${anchor_line_length} + 1")
    string(SUBSTRING "${content}" 0 ${insert_at} head)
    string(SUBSTRING "${content}" ${insert_at} -1 tail)
    file(WRITE "${SOURCE_DIR}/${file}" "${head}${line}\n${tail}")
endfunction()

insert_after(tests/Makefile
    [[include $(SRC_PATH)/tests/fate/cover-art.mak]]
    [[include $(SRC_PATH)/tests/fate/cropdetect-hw.mak]])
