use strict;
use warnings;
use ExtUtils::Manifest qw(maniread);
use Test::More;

eval { require Test::Strict; 1 }
    or plan skip_all => 'Test::Strict is required for syntax and pragma checks';

my @files = sort grep { /\.(?:pm|pl|PL|t)\z/ } keys %{maniread()};
ok(@files, 'Found shipped Perl sources');
for my $file (@files) {
    Test::Strict::syntax_ok($file);
    next if $file eq 'lib/GO/TermFinder/Native.pm';
    Test::Strict::strict_ok($file);
    Test::Strict::warnings_ok($file);
}
done_testing();
