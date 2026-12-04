use strict;
use warnings;
use Test::More;

eval { require Test::Pod::Coverage; Test::Pod::Coverage->VERSION(1.00); 1 }
    or plan skip_all => 'Test::Pod::Coverage 1.00 is required for POD coverage checks';

# The SWIG wrapper is generated and has no POD.
my @modules = sort grep { $_ ne 'GO::TermFinder::Native' } Test::Pod::Coverage::all_modules();
ok(@modules, 'Found the Perl modules');
Test::Pod::Coverage::pod_coverage_ok($_) for @modules;
done_testing();
