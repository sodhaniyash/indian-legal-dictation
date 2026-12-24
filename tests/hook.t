#!/usr/bin/perl
# Run: prove tests/
# To test the Windows version instead, set HOOK_EXE to the compiled program.
use strict; use warnings; use utf8;
use Test::More; use File::Temp 'tempdir'; use File::Copy 'copy'; use FindBin;
binmode(Test::More->builder->$_, ':encoding(UTF-8)') for qw(output failure_output);
$ENV{HANDY_HOOK_TEST} = 1;    # no real keystrokes
my $d = tempdir(CLEANUP => 1);
my $exe = $ENV{HOOK_EXE};
copy($exe || "$FindBin::Bin/../mac/transcription", "$d/transcription") or die $!;
my $run = $exe ? ($ENV{HOOK_RUNNER} // '') . qq{ "$d/transcription"} : qq{perl "$d/transcription"};
copy("$FindBin::Bin/../legal-fixes.txt", "$d/legal-fixes.txt") or die $!;

sub hook {
    my ($in) = @_;
    open(my $o, '>:encoding(UTF-8)', "$d/in") or die $!; print $o $in; close $o;
    open(my $p, '-|:encoding(UTF-8)', qq{$run < "$d/in"}) or die $!;
    local $/; my $out = <$p> // ''; close $p; is($?, 0, "exit 0: $in"); return $out;
}
sub same { is(hook($_[0]), $_[0], "unchanged: $_[0]") }

# Ordinary legal sentences must come through untouched.
open(my $b, '<:encoding(UTF-8)', "$FindBin::Bin/../benchmark/sentences.txt") or die $!;
while (<$b>) { chomp; same($_) if length }
for my $set (qw(dev heldout)) {
    open(my $s, '<:encoding(UTF-8)', "$FindBin::Bin/../benchmark/$set.txt") or die $!;
    while (<$s>) { chomp; tr/[]//d; same($_) if length }
}
same('It was filed within the period of limitation.');
same('Please delete that clause from the draft.');
same('See the next line of the order.');
same('Ram vs. state of Kerala was cited.');
same('अदालत ने ज़मानत अर्ज़ी खारिज कर दी है।');

is(hook('The order is bad full stop it must go'), 'The order is bad. It must go', 'full stop');
is(hook('First point new paragraph second point'), "First point\n\nSecond point", 'new paragraph');
is(hook('the Act open bracket as amended close bracket applies'), 'The Act (as amended) applies', 'brackets');
is(hook('Keep this. Drop this. Scratch that. And go on.'), 'Keep this. And go on.', 'scratch that');
is(hook('It is hit by race judicata.'), 'It is hit by res judicata.', 'mishearing fixed');

is(hook('It is barred under order 8 rule 1 of the Code.'), 'It is barred under Order VIII Rule 1 of the Code.', 'order and rule, digits');
is(hook('Apply under Order thirty-nine, Rule one.'), 'Apply under Order XXXIX Rule 1.', 'order and rule, words');
is(hook('Apply under Order 39 Rules 1 and 2.'), 'Apply under Order XXXIX Rules 1 and 2.', 'order with two rules');
is(hook('Apply under order vii rule 11.'), 'Apply under Order VII Rule 11.', 'order already roman');
same('The Court passed an order. Rule 11 was not considered.');
same('By order 12 persons were removed.');
is(hook('Apply under Order Thirty Nine, Rules One and Two, is pending.'), 'Apply under Order XXXIX Rules 1 and 2, is pending.', 'order with two spoken rules');
is(hook('A complaint under section one thirty eight of the Act.'), 'A complaint under Section 138 of the Act.', 'section, spoken');
is(hook('Under Section four hundred and twenty.'), 'Under Section 420.', 'section, hundred');
is(hook('Under Section thirty four and Article two twenty-six.'), 'Under Section 34 and Article 226.', 'section and article');
is(hook('Under Sections 498a and 34.'), 'Under Sections 498A and 34.', 'section with letter');
same('One of the two witnesses signed after thirty days.');
same('This section deals with ten persons.');
same('The articles were seized by three officers.');
same('Rule 11 was amended.');
is(hook('Charged under Section one zero three of the Act.'), 'Charged under Section 103 of the Act.', 'section, digit by digit');
is(hook('Under Article to twenty seven of the Constitution.'), 'Under Article 227 of the Constitution.', 'two misheard as to');
same('We refer the section to ten experts.');
is(hook('Under the Bharatiya Niyaya Sanhita, the Taisildar.'), 'Under the Bharatiya Nyaya Sanhita, the Tehsildar.', 'fix with a wildcard');
same('The Audi Alto was seized after the expiry of thirty days.');
same('The road surface was damaged and the mason claimed his wages.');
is(hook('Heard. Race judicata applies to the offense.'), 'Heard. Res judicata applies to the offence.', 'fix keeps the sentence capital');
is(hook('The learned council filed the Vakalatnamur. The Council of Ministers met.'), 'The learned counsel filed the vakalatnama. The Council of Ministers met.', 'counsel, not council, after learned');
is(hook('They want to crore rupees yar, up from 5 lakh to 7 lakh.'), 'They want two crore rupees yaar, up from 5 lakh to 7 lakh.', 'two crore, not to crore');
is(hook('the honorable Supreme Court held so.'), "The Hon'ble Supreme Court held so.", 'longer fixes win');

hook('Hearing on 15th May, reply by 5th May.');
SKIP: {   # on Windows the user's own AppData folder is already private
    skip 'file modes', 1 if $exe;
    is((stat "$d/last_dictation.txt")[2] & 077, 0, 'last dictation is private to the user');
}
is(hook('Correct 5th to 6th.'), 'Hearing on 15th May, reply by 6th May.', 'correct X to Y, whole words');
is(hook('Delete that.'), '', 'delete that, alone');
is(hook('Correct 6th to 7th.'), 'Correct 6th to 7th.', 'nothing to correct: typed as spoken');
done_testing;
