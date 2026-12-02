use strict;
use warnings;
use File::Temp qw(tempfile);
use Test::More;
use GO::Utils::File;

for my $format (['LF', "\n"], ['CRLF', "\r\n"], ['CR', "\r"]) {
    my ($name, $separator) = @$format;
    my ($file, $path) = tempfile(UNLINK => 1);
    binmode $file or die "Cannot set binary mode for $path: $!";
    print {$file} join($separator, '', '  0  ', '  ', "\tGENE1\t", '', 'GENE2')
        or die "Cannot write $path: $!";
    close $file or die "Cannot close $path: $!";

    is_deeply(
        [GO::Utils::File::GenesFromFile($path)],
        ['0', 'GENE1', 'GENE2'],
        "$name preserves zero and the final unterminated line while skipping blank lines",
    );
}

done_testing();
