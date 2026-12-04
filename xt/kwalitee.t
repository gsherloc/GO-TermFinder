use strict;
use warnings;
use Test::More;

plan skip_all => 'Run this check from an unpacked source distribution'
    unless -f 'META.json' && -f 'META.yml';
eval { require Test::Kwalitee; 1 }
    or plan skip_all => 'Test::Kwalitee is required for the packaging checks';

# The strictness and POD checks run separately under xt. The generated
# SWIG wrapper has no strict pragma.
local $ENV{RELEASE_TESTING} = 1;
Test::Kwalitee::kwalitee_ok(qw(-use_strict -has_test_pod -has_test_pod_coverage));
done_testing();
