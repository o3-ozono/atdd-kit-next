# Paths for the tests of files that are given as absolute paths.
# Source cart.sh first.
#
# through_link: enter the current project again through a symbolic link. $PWD
# then names the project in another way than its physical path does.
# It sets real to the physical path of the project, which does not start with
# $PWD, and outside to the physical path of a new folder beside the project.
through_link() {
  real="$(pwd -P)"
  ln -s "$real" "$real.link"
  cd "$real.link" || exit 1
  proj="$PWD"
  mkdir -p "$real.outside"
  outside="$real.outside"
  outside_rel="../${real##*/}.outside"
}

# record_files: the names of the record files of the project.
record_files() { (cd .atdd-kit/run && ls -- *.records 2>/dev/null) | paste -sd ' ' -; }

# recorded_paths: the paths of the test files in the records, each one once.
recorded_paths() { awk -F '\t' '$1 == "file" { print $3 }' .atdd-kit/run/*.records 2>/dev/null | sort -u | paste -sd ' ' -; }
