use strict;
use warnings;
use File::Spec;
use File::Temp qw(tempdir);
use Test::More;
use GO::OntologyProvider::OboParser;
use GO::View;

plan skip_all => 'Graphviz dot is required' unless grep {
    -x File::Spec->catfile($_, $^O eq 'MSWin32' ? 'dot.exe' : 'dot')
} File::Spec->path;

my $directory = tempdir(CLEANUP => 1);
my $obo = File::Spec->catfile($directory, 'test.obo');
open my $fixture, '>', $obo or die "Cannot write $obo: $!";
print {$fixture} <<'OBO';
format-version: 1.2

[Term]
id: GO:0008150
name: biological_process
namespace: biological_process

[Term]
id: GO:9000001
name: test process with decimal layout coordinates
namespace: biological_process
is_a: GO:0008150
OBO
close $fixture or die "Cannot close $obo: $!";

my $ontology = GO::OntologyProvider::OboParser->new(ontologyFile => $obo, aspect => 'P');
my $view = GO::View->new(
    -ontologyProvider => $ontology,
    -goid => 'GO:0008150',
    -configFile => File::Spec->catfile('examples', 'GoView.conf'),
    -imageDir => $directory,
    -imageName => 'custom',
    -nodeUrl => 'https://example.invalid/<REPLACE_THIS>',
);
ok($view->graph, 'Ontology-only view creates a graph');
is($view->showGraph, $view->imageFile, 'Rendering returns the requested image path');
ok(-s $view->imageFile, 'Requested image exists and is nonempty');
like($view->imageMap // '', qr{custom.(?:png|gif)}, 'Image map points to the requested image');
like($view->imageMap // '', qr{example.invalid/GO:\d+}i, 'Image map contains a GO node link');

my $image_only = GO::View->new(
    -ontologyProvider => $ontology,
    -goid => 'GO:0008150',
    -configFile => File::Spec->catfile('examples', 'GoView.conf'),
    -imageDir => $directory,
    -imageName => 'image-only',
    -nodeUrl => 'https://example.invalid/<REPLACE_THIS>',
);
is($image_only->createImage, $image_only->imageFile, 'Image-only path returns the requested image');
ok(-s $image_only->imageFile, 'Image-only output exists and is nonempty');

$image_only->showGraph;
like($image_only->imageMap // '', qr{example[.]invalid/GO:[0-9]+}i,
    'Image-only mode does not prevent a later image map');

my $empty = GO::View->new(
    -ontologyProvider => $ontology,
    -goid => 'GO:0008150',
    -configFile => File::Spec->catfile('examples', 'GoView.conf'),
    -imageDir => $directory,
    -annotationProvider => bless({}, 'UnusedAnnotationProvider'),
    -termFinder => [],
    -aspect => 'P',
);
ok(!$empty->graph, 'Enrichment view with no passing terms has no graph');

my $zero_cutoff = GO::View->new(
    -ontologyProvider => $ontology,
    -goid => 'GO:0008150',
    -configFile => File::Spec->catfile('examples', 'GoView.conf'),
    -imageDir => $directory,
    -annotationProvider => bless({}, 'UnusedAnnotationProvider'),
    -termFinder => [{
        NODE => $ontology->nodeFromId('GO:9000001'),
        CORRECTED_PVALUE => 0.005,
        ANNOTATED_GENES => {},
    }],
    -aspect => 'P',
    -pvalueCutOff => 0,
);
ok(!$zero_cutoff->graph, 'A positive p-value does not pass a zero view cutoff');

{
    no warnings qw(redefine once);
    local *GraphViz::as_text = sub { return "digraph test {}\n" };
    unlink $image_only->imageFile or die "Cannot remove test output: $!";
    is($image_only->createImage, $image_only->imageFile, 'Fallback honors the requested path');
    ok(-s $image_only->imageFile, 'Fallback wrote the requested image');
}

done_testing();
