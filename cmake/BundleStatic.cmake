# GNU binutils: retain the library API and reachable dependency sections.
function(run)
	execute_process(COMMAND ${ARGV}
		OUTPUT_VARIABLE output RESULT_VARIABLE result)
	if (NOT result STREQUAL "0")
		message(FATAL_ERROR "Bundling command failed (${result}): ${ARGV}")
	endif ()
	set(output "${output}" PARENT_SCOPE)
endfunction()

# Root every defined API symbol, not just those used by one application.
run("${NM}" -g --defined-only --format=posix "${TXJ}")
string(REPLACE "\n" ";" symbols "${output}")
set(roots)
set(exports "")
foreach (symbol IN LISTS symbols)
	if (symbol MATCHES "^([^ ]+) [A-Za-z] ")
		list(APPEND roots "--undefined=${CMAKE_MATCH_1}")
		string(APPEND exports "${CMAKE_MATCH_1}\n")
	endif ()
endforeach ()
if (NOT roots)
	message(FATAL_ERROR "No Texject API roots found")
endif ()
run("${LD}" -r --gc-sections ${roots} -o "${TXJ}.selected.o"
	--whole-archive "${TXJ}" --no-whole-archive
	--start-group "${LOGGER}" "${BASE}" --end-group)

# Preserve weak/COMDAT globals for C++ coalescing; localize other dependency
# definitions so linking the full dependency libraries cannot collide.
run("${NM}" -g --defined-only --format=posix "${TXJ}.selected.o")
string(REPLACE "\n" ";" symbols "${output}")
foreach (symbol IN LISTS symbols)
	if (symbol MATCHES "^([^ ]+) [WVu] ")
		string(APPEND exports "${CMAKE_MATCH_1}\n")
	endif ()
endforeach ()
file(WRITE "${TXJ}.exports" "${exports}")
run("${OBJCOPY}" "--keep-global-symbols=${TXJ}.exports"
	--strip-unneeded "${TXJ}.selected.o")
file(REMOVE "${TXJ}.bundled")
run("${AR}" qcs "${TXJ}.bundled" "${TXJ}.selected.o")
file(RENAME "${TXJ}.bundled" "${TXJ}")
