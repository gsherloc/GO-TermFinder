use strict;
use warnings;
use Test::More;

eval { require Test::Pod; Test::Pod->VERSION(1.00); 1 }
    or plan skip_all => 'Test::Pod 1.00 is required for POD syntax checks';

Test::Pod::all_pod_files_ok(Test::Pod::all_pod_files(qw(lib examples)));
