# SPDX-FileCopyrightText: 2026 Iain Chesworth
# SPDX-License-Identifier: GPL-3.0-or-later
#
#   cmake -DGZIP_INPUT=<file> -DGZIP_OUTPUT=<file>.gz -P GzipFile.cmake
#
# Compresses one file with CMake's own archive code, so no host needs a gzip program.
cmake_minimum_required(VERSION 4.0)

if(NOT GZIP_INPUT OR NOT GZIP_OUTPUT)
    message(FATAL_ERROR "GzipFile: set GZIP_INPUT and GZIP_OUTPUT")
endif()

file(ARCHIVE_CREATE
    OUTPUT "${GZIP_OUTPUT}"
    PATHS "${GZIP_INPUT}"
    FORMAT raw
    COMPRESSION GZip
    COMPRESSION_LEVEL 9)
