use ExtUtils::MakeMaker;

use strict;
use warnings;

sub MY::postamble {
    return <<'MAKE_FRAG';

regenerate-swig:
	swig -perl -c++ -Inative -outdir lib/GO/TermFinder -o native/Native_wrap.cxx native/Native.i

MAKE_FRAG
}

# See lib/ExtUtils/MakeMaker.pm for details of how to influence
# the contents of the Makefile that is written.

WriteMakefile(
	      'NAME'		=> 'GO::TermFinder',
	      'VERSION_FROM'	=> 'VERSION', # finds $VERSION
	      'PREREQ_PM'	=> { Storable     => '1.0.1.12',
				     GD           => 0, # comment this out if you don't want to use GO::View 
				     GraphViz     => 0, # comment this out if you don't want to use GO::View 
				     CGI          => 0,  # needed for GO::TermFinderReport::Html
				     'Test::More' => 0
				 },
	      'NO_META'         => 1,
	      ($] >= 5.005 ?    ## Add these new keywords supported since 5.005
	       (ABSTRACT        => 'A collection of modules for working with gene ontologies',
		AUTHOR          => 'Gavin Sherlock <gsherloc@stanford.edu>') : ()),
	      );
