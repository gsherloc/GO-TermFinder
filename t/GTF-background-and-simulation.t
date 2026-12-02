use strict;
use warnings;
use File::Temp qw(tempfile);
use IPC::Open2 qw(open2);
use Test::More;
use GO::AnnotationProvider::AnnotationParser;
use GO::OntologyProvider::OboParser;
use GO::TermFinder;

my ($obo, $obo_path) = tempfile(SUFFIX => '.obo', UNLINK => 1);
print {$obo} <<'OBO';
format-version: 1.2

[Term]
id: GO:0008150
name: biological_process
namespace: biological_process

[Term]
id: GO:9000001
name: test process
namespace: biological_process
is_a: GO:0008150
OBO
close $obo or die $!;

my ($gaf, $gaf_path) = tempfile(SUFFIX => '.gaf', UNLINK => 1);
for my $gene (qw(A B C D)) {
    my $term = $gene eq 'A' || $gene eq 'B' ? 'GO:0008150' : 'GO:9000001';
    print {$gaf} join("\t", 'TEST', $gene, $gene, '', $term, 'PMID:1', 'TAS', '',
        'P', '', '', 'gene', 'taxon:4932', '20261202', 'TEST'), "\n";
}
close $gaf or die $!;

my $ontology = GO::OntologyProvider::OboParser->new(ontologyFile => $obo_path, aspect => 'P');
my $annotation = GO::AnnotationProvider::AnnotationParser->new(annotationFile => $gaf_path);
my %args = (ontologyProvider => $ontology, annotationProvider => $annotation, aspect => 'P');
local $GO::TermFinder::WARNINGS = 0;

my $expanded = GO::TermFinder->new(%args, totalNumGenes => 8);
my ($expanded_root) = $expanded->findTerms(genes => [qw(A B)], correction => 'none');
is($expanded_root->{NODE}->goid, 'GO:0008150', 'Direct hits produce an aspect-root hypothesis');
is($expanded_root->{TOTAL_NUM_ANNOTATIONS}, 2, 'Extra unannotated background genes do not count toward the aspect root');
cmp_ok(abs($expanded_root->{PVALUE} - 1/28), '<', 1e-12, 'Expanded background gives the exact direct-hit p-value');

my $plain = GO::TermFinder->new(%args);
my @all = $plain->findTerms(genes => [qw(A B C D)], correction => 'none');
my ($full_root) = grep { $_->{NODE}->goid eq 'GO:0008150' } @all;
is($full_root->{NUM_ANNOTATIONS}, 2, 'Only two query genes directly annotate the aspect root');
is_deeply($full_root->{ANNOTATED_GENES}, { A => 'A', B => 'B' }, 'Reported genes match the direct aspect-root hits');
my @oversized = $plain->findTerms(genes => [qw(A B C D UNKNOWN)], correction => 'none');
is_deeply(\@oversized, [], 'Oversized queries return no results');
my @after = $plain->findTerms(genes => [qw(C D)], correction => 'none');
is($after[0]{NODE}->goid, 'GO:9000001', 'A valid query works after an oversized query');

my $restricted = GO::TermFinder->new(%args, population => [qw(A B UNKNOWN1 UNKNOWN2)]);
my @pool = $restricted->__samplingPopulation;
{
    no warnings qw(redefine once);
    local *GO::TermFinder::__listOfRandomGenes = sub {
        my (undef, $names) = @_;
        return [grep { /^(?:A|B)$|UNKNOWN1$/ } @$names];
    };
    my ($mixed) = $restricted->__runOneSimulation(\@pool, 3, scalar @pool);
    cmp_ok(abs($mixed->{PVALUE} - 0.5), '<', 1e-12, 'A mixed draw retains its unannotated member');
}
{
    no warnings qw(redefine once);
    local *GO::TermFinder::__listOfRandomGenes = sub {
        my (undef, $names) = @_;
        return [grep { /UNKNOWN[12]$/ } @$names];
    };
    my ($real) = $restricted->findTerms(genes => [qw(A B)], calculateFDR => 1);
    is($real->{FDR_RATE}, 1, 'All-unannotated simulation draws contribute at the same cutoff');
    is_deeply([sort $restricted->genesDatabaseIds], [qw(A B)], 'FDR restores the original query');
}

my ($genes, $genes_path) = tempfile(UNLINK => 1);
print {$genes} "C\nD\nD\n";
close $genes or die $!;
my $client = open2(my $output, my $input, $^X, '-Mblib', 'examples/termFinderClient.pl');
print {$input} join("\n", $obo_path, 'P', $gaf_path, $genes_path, 8, '');
close $input or die $!;
my $report = do { local $/; <$output> };
close $output or die $!;
waitpid($client, 0);
is($?, 0, 'The example client completes with duplicate input genes');
like($report, qr/^NUM_ANNOTATIONS\t2 of 2 in the list, vs 2 of 8 in the genome$/m,
    'The example client reports the effective query and background sizes');

done_testing();
