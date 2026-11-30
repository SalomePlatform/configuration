# Copyright (C) 2013-2026  CEA, EDF, OPEN CASCADE
#
# This library is free software; you can redistribute it and/or
# modify it under the terms of the GNU Lesser General Public
# License as published by the Free Software Foundation; either
# version 2.1 of the License, or (at your option) any later version.
#
# This library is distributed in the hope that it will be useful,
# but WITHOUT ANY WARRANTY; without even the implied warranty of
# MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the GNU
# Lesser General Public License for more details.
#
# You should have received a copy of the GNU Lesser General Public
# License along with this library; if not, write to the Free Software
# Foundation, Inc., 59 Temple Place, Suite 330, Boston, MA  02111-1307 USA
#
# See http://www.salome-platform.org/ or email : webmaster.salome@opencascade.com
#
# Author: Adrien Bruneton
#

# Python libraries detection for SALOME
#
#  !! Please read the generic detection procedure in SalomeMacros.cmake !!
#

# Use the PYTHON_ROOT_DIR if PYTHONLIBS_ROOT_DIR is not defined:
SET(PYTHON_ROOT_DIR "$ENV{PYTHON_ROOT_DIR}" CACHE PATH "Path to the Python installation (libs+interpreter)")
IF(EXISTS "${PYTHON_ROOT_DIR}" AND (NOT PYTHONLIBS_ROOT_DIR))
  MESSAGE(STATUS "Setting PYTHONLIBS_ROOT_DIR to: ${PYTHON_ROOT_DIR}")
  SET(PYTHONLIBS_ROOT_DIR "${PYTHON_ROOT_DIR}" CACHE PATH "Path to PythonLibs directory")
ENDIF()
IF (SALOMEPYTHONINTERP_FOUND AND NOT "${PYTHON_VERSION_STRING}" STREQUAL "") 
   # Trying to search libraries with same version as an interpreter version
   SET(PythonLibs_FIND_VERSION ${PYTHON_VERSION_STRING})
   SET(PythonLibs_FIND_VERSION_MAJOR ${PYTHON_VERSION_MAJOR})
ENDIF()
IF(WIN32 AND NOT MINGW)
  SET(CMAKE_LIBRARY_PATH "${PYTHON_ROOT_DIR}/libs")
  SET(PYTHON_INCLUDE_DIR "${PYTHON_ROOT_DIR}/include")
ENDIF()
IF(APPLE)
  SET(_python_xy "${PYTHON_VERSION_MAJOR}.${PYTHON_VERSION_MINOR}")
  # python-config of the detected interpreter first (PYTHON_ROOT_DIR, then the
  # directory of PYTHON_EXECUTABLE), not one of another Python found in PATH
  SET(_python_config_hints)
  IF(PYTHON_ROOT_DIR)
    LIST(APPEND _python_config_hints "${PYTHON_ROOT_DIR}/bin")
  ENDIF()
  IF(PYTHON_EXECUTABLE)
    GET_FILENAME_COMPONENT(_python_exe_dir "${PYTHON_EXECUTABLE}" DIRECTORY)
    LIST(APPEND _python_config_hints "${_python_exe_dir}")
  ENDIF()
  FIND_PROGRAM(PYTHON_CONFIG_EXECUTABLE
    NAMES python${_python_xy}-config python${PYTHON_VERSION_MAJOR}-config
    HINTS ${_python_config_hints})

  # On macOS python-config is a Python script whose first line is the absolute
  # path of the interpreter at install time: if this path no longer exists
  # (moved or renamed installation) or the interpreter does not start, it
  # prints nothing. The error was ignored and the include directory and the
  # library were computed from an empty prefix (/include/python3.X).
  SET(python_prefix)
  SET(_python_prefix_from)
  IF(PYTHON_CONFIG_EXECUTABLE)
    EXECUTE_PROCESS(COMMAND ${PYTHON_CONFIG_EXECUTABLE} --prefix
                    OUTPUT_VARIABLE python_prefix
                    ERROR_VARIABLE _python_config_error
                    RESULT_VARIABLE _python_config_result
                    OUTPUT_STRIP_TRAILING_WHITESPACE
                    ERROR_STRIP_TRAILING_WHITESPACE)
    IF(NOT _python_config_result EQUAL 0 OR NOT IS_DIRECTORY "${python_prefix}")
      MESSAGE(WARNING "\"${PYTHON_CONFIG_EXECUTABLE} --prefix\" failed "
                      "(${_python_config_result}): '${python_prefix}' ${_python_config_error}")
      SET(python_prefix)
    ELSE()
      SET(_python_prefix_from "${PYTHON_CONFIG_EXECUTABLE}")
    ENDIF()
  ENDIF()
  # same value, asked to the detected interpreter
  IF(NOT python_prefix AND PYTHON_EXECUTABLE)
    EXECUTE_PROCESS(COMMAND ${PYTHON_EXECUTABLE} -c "import sysconfig; print(sysconfig.get_config_var('prefix'))"
                    OUTPUT_VARIABLE python_prefix
                    RESULT_VARIABLE _python_config_result
                    OUTPUT_STRIP_TRAILING_WHITESPACE ERROR_QUIET)
    IF(NOT _python_config_result EQUAL 0 OR NOT IS_DIRECTORY "${python_prefix}")
      SET(python_prefix)
    ELSE()
      SET(_python_prefix_from "${PYTHON_EXECUTABLE}")
    ENDIF()
  ENDIF()
  IF(NOT python_prefix AND IS_DIRECTORY "${PYTHON_ROOT_DIR}")
    SET(python_prefix "${PYTHON_ROOT_DIR}")
    SET(_python_prefix_from "PYTHON_ROOT_DIR")
  ENDIF()

  IF(NOT python_prefix)
    MESSAGE(SEND_ERROR "Python prefix not found (python${_python_xy}-config, "
                       "PYTHON_EXECUTABLE, PYTHON_ROOT_DIR), but python is required.")
  ELSE()
    SET(PYTHON_INCLUDE_DIR ${python_prefix}/include/python${_python_xy})
    SET(PYTHON_LIBRARY ${python_prefix}/lib/libpython${_python_xy}${CMAKE_SHARED_LIBRARY_SUFFIX})
    SET(PYTHON_MAJOR_VERSION ${PYTHON_VERSION_MAJOR})
    SET(PYTHON_MINOR_VERSION ${PYTHON_VERSION_MINOR})
    MESSAGE(STATUS "Python prefix: ${python_prefix} (from ${_python_prefix_from})")
    MESSAGE(STATUS "Python libraries: ${PYTHON_LIBRARY}")
    MESSAGE(STATUS "Python include dir: ${PYTHON_INCLUDE_DIR}")
  ENDIF()
ENDIF()

SALOME_FIND_PACKAGE_AND_DETECT_CONFLICTS(PythonLibs PYTHON_INCLUDE_DIR 2)

IF(SALOMEPYTHONLIBS_FOUND) 
  SALOME_ACCUMULATE_HEADERS(PYTHON_INCLUDE_DIR)
  SALOME_ACCUMULATE_ENVIRONMENT(LD_LIBRARY_PATH ${PYTHON_LIBRARIES})
ENDIF()

## Specifics -- check matching version with Interpreter if already detected:
IF (SALOMEPYTHONLIBS_FOUND AND SALOMEPYTHONINTERP_FOUND)
  # Now ensure versions are matching
  SALOME_EXTRACT_VERSION(${PYTHONLIBS_VERSION_STRING} maj_lib min_lib patch_lib)
  SALOME_EXTRACT_VERSION(${PYTHON_VERSION_STRING} maj_inter min_inter patch_inter)
  IF("${maj_lib}.${min_lib}.${patch_lib}" STREQUAL "${maj_inter}.${min_inter}.${patch_inter}")
    MESSAGE(STATUS "Python libs and interpreter versions are matching: ${PYTHONLIBS_VERSION_STRING}")
  ELSE()
    MESSAGE(FATAL_ERROR "Python libs and interpreter versions are NOT matching: ${PYTHONLIBS_VERSION_STRING} vs ${PYTHON_VERSION_STRING}")
  ENDIF()
ENDIF()
