#!/bin/bash
# Keyboard scramble prank for macOS.
# Run with:  bash scramble.command
# Every letter key now types a different random letter, everywhere.
#
# TO UNDO: run unscramble.command, OR just reboot the Mac, OR paste:
#   hidutil property --set '{"UserKeyMapping":[]}'

MAP=$(perl -e '
my @ids = (0x04..0x1D);          # HID usage ids for the letters a..z
my @perm = 0..$#ids;
# shuffle into a "derangement" so no key maps to itself
do {
  for (my $i=$#perm; $i>0; $i--){ my $j=int(rand($i+1)); @perm[$i,$j]=@perm[$j,$i]; }
  $bad=0; for my $i (0..$#perm){ $bad=1 if $perm[$i]==$i; }
} while($bad);
my @e;
for my $i (0..$#ids){
  push @e, sprintf(q({"HIDKeyboardModifierMappingSrc":0x7%08x,"HIDKeyboardModifierMappingDst":0x7%08x}),
                   $ids[$i], $ids[$perm[$i]]);
}
print "{\"UserKeyMapping\":[".join(",",@e)."]}";
')

hidutil property --set "$MAP" >/dev/null
echo "Keyboard scrambled. Every letter now types a different one."
echo "Undo: run unscramble.command, or reboot."
