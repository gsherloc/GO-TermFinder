use ExtUtils::MakeMaker;
use File::Spec;
use strict;
use warnings;

use constant CYGWIN => $^O =~ /cygwin/i ? 1 : 0;
use constant MSWIN  => $^O =~ /MSWin32|Windows_NT/i ? 1 : 0;

my $CC = 'g++';

if (MSWIN || CYGWIN) {
    $CC .= '.exe';
}

my $found = 0;

foreach my $directory (File::Spec->path()) {
    my $candidate = File::Spec->catfile($directory, $CC);

    if (-f $candidate && -x $candidate) {
        $found = 1;
        last;
    }
}

unless ($found) {
    die "Unable to locate $CC in PATH.\n"
      . "Please install a C++ compiler and try again.\n";
}

my %makeArgs = (
    'NAME'   => 'GO::TermFinder::Native',
    'LIBS'   => ['-lm'],
    'CC'     => $CC,
    'LD'     => $CC,
    'OBJECT' => 'Distributions.o Native_wrap.o',
);

if (CYGWIN) {
    $makeArgs{LDDLFLAGS} = q[-shared];
}

if ($^O eq 'linux') {
    $makeArgs{dynamic_lib} = { OTHERLDFLAGS => '-lstdc++' };
}

WriteMakefile(%makeArgs);
