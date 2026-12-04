use strict;
use warnings;
use ExtUtils::Manifest qw(maniread);
use Test::More;

eval { require Test::Perl::Critic; 1 }
    or plan skip_all => 'Test::Perl::Critic is required for the Perl::Critic checks';

Test::Perl::Critic->import(-severity => 5, -profile => 'xt/.perlcriticrc');

my @files = sort grep { /\.(?:pm|pl|PL|t)\z/ && !m{/Native\.pm\z} }
    keys %{maniread()};
ok(@files, 'Found shipped Perl sources');
Test::Perl::Critic::critic_ok($_) for @files;
done_testing();
