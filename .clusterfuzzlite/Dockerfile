# ClusterFuzzLite build image for countdown::solver's fuzz harnesses (see
# libs/solver/fuzz/). base-builder provides the clang toolchain, libFuzzer, and
# sanitizer runtimes; build.sh wires them into this project's CMake build.
FROM gcr.io/oss-fuzz-base/base-builder:v1@sha256:9f02f0b5332215d8d1ddaf2955f28caecf8e190eb648982b5665b1b3c62fbf81

# The base image's bundled CMake predates this project's CMake >=4
# requirement (see top-level CMakeLists.txt) - get a current one from PyPI
# rather than fighting apt/Ubuntu-release package availability.
COPY .clusterfuzzlite/requirements.txt /tmp/clusterfuzzlite-requirements.txt
RUN pip3 install --require-hashes -r /tmp/clusterfuzzlite-requirements.txt

COPY . $SRC/CountdownSolver
WORKDIR $SRC/CountdownSolver
COPY ./.clusterfuzzlite/build.sh $SRC/
