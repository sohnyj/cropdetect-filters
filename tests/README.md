# Tests

The tests check that `cropdetect_vulkan` and `cropdetect_cuda` set the same
metadata as FFmpeg's `cropdetect`. They are tests of FFmpeg's own test suite,
[FATE](https://ffmpeg.org/fate.html), and are added to an FFmpeg checkout by
`patch/ffmpeg-add-cropdetect-fate-tests.patch`. They need no sample files.

## Tests

Each test runs with `cropdetect`, `cropdetect_vulkan` and `cropdetect_cuda`, as
`fate-filter-<filter>-<test>`:

| Test | Covers |
| --- | --- |
| `nv12` | Bars at the top and bottom, semi-planar format |
| `yuv420p` | Bars at the left and right, planar format |
| `p010` | Samples in the high bits, size that is not a multiple of 32 |
| `yuv444p10` | 10 bits, 4:4:4, `round=16`, area kept across frames without `reset` |
| `outliers` | Bright lines in the bars with `max_outliers` |
| `limit-command` | `limit` command during playback |

The three filters are compared with the same references. If only a hardware
filter fails, the fault is in that filter or its device. If `cropdetect` fails
too, FFmpeg has changed it, and the hardware filters may have to follow.

Not covered are:

- Frames from the nvdec and Vulkan decoders, as the tests upload their frames
  with `hwupload` and `hwupload_cuda`.
- The mpv script.

## Running the tests

`cropdetect_vulkan` needs a Vulkan device, for which a software driver such as
Mesa's llvmpipe is enough. `cropdetect_cuda` needs an NVIDIA GPU, and its tests
fail without one.

1. Apply the patches to an FFmpeg checkout:

   ```
   cmake -DSOURCE_DIR=<ffmpeg> -P patch/ffmpeg-add-cropdetect_vulkan-filter.cmake
   cmake -DSOURCE_DIR=<ffmpeg> -P patch/ffmpeg-add-cropdetect_cuda-filter.cmake
   cmake -DSOURCE_DIR=<ffmpeg> -P patch/ffmpeg-add-cropdetect-fate-tests.cmake
   ```

   The patch of one of the filters can be left out, and so are its tests then.

2. Configure FFmpeg as described under [Building](../README.md#building), and
   build it. For a build with only what the tests need, take the options from
   [`fate.yml`](../.github/workflows/fate.yml).

3. Check that the tests are listed. FATE leaves out the tests of a filter that
   is not configured, without an error:

   ```
   make fate-list | grep cropdetect_
   ```

4. Run them:

   ```
   make -k fate-filter-cropdetect fate-filter-cropdetect_vulkan fate-filter-cropdetect_cuda
   ```

   A single test runs with, for example, `make fate-filter-cropdetect_cuda-p010`.
   The output of a failed test is in `tests/data/fate/` of the build directory.

## Updating the references

Generate the references with `cropdetect` only. Generated with a hardware
filter, they would hide its faults:

```
make fate-filter-cropdetect GEN=1
```

This overwrites the files in `tests/ref/fate/` of the FFmpeg checkout. Review
the changes, and then regenerate the patch from them.

## GitHub Actions

[`fate.yml`](../.github/workflows/fate.yml) applies the patches to FFmpeg
master, builds the filters and runs the tests on every push to `main`, on pull
requests and on demand. The runner has no GPU, so `cropdetect_vulkan` runs on
llvmpipe, and `cropdetect_cuda` is only built. The summary of a run names the
FFmpeg commit that was tested, and the logs of a failed run are attached to it.
