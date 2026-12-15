#!/bin/sh
# Build the VOLs distribution for GNU nano 2.9.8 on SCO OpenServer 5.
#
# Runs ON THE SCO BOX, where CDMT lives. Needs prebuilt/nano-2.9.8-sco.tar.gz,
# which is gitignored and comes from the releases page.
#
#   MKVOL=/u1/mkvol.sh sh vols/build-vols.sh
#
# Written for the original Bourne shell: backticks, no $(...).

# Root's umask on the build box is 0077, and a non-login shell never reads
# /etc/profile, where SCO sets it to 022. Anything built and tarred here comes
# out unreadable to every user but root unless this is set.
umask 022

VERSION=2.9.8
CODE=NANO
VENDOR=Scoexpert

MKVOL=${MKVOL:-/u1/mkvol.sh}
OUT=${OUT:-/u1/vols/$CODE}
STAGE=${STAGE:-/u1/stage/nano}

here=`dirname $0`
REPO=`cd $here/.. && pwd`

[ -f "$MKVOL" ] || { echo "build-vols.sh: no mkvol.sh at $MKVOL (set \$MKVOL)" >&2; exit 1; }
TARBALL=$REPO/prebuilt/nano-2.9.8-sco.tar.gz
[ -f "$TARBALL" ] || { echo "build-vols.sh: $TARBALL missing" >&2; exit 1; }

rm -rf $STAGE $STAGE.export
mkdir -p `dirname $STAGE`
cd `dirname $STAGE` || exit 1
gzip -dc $TARBALL | tar xf - || { echo "build-vols.sh: unpack failed" >&2; exit 1; }
mv install `basename $STAGE`
cd $STAGE || exit 1

# bin/rnano is a symlink to nano. CDMT records a symlink as a SYML carrying
# its own export, and custom -r then leaves that public link behind as a
# dangling one, so it becomes a real copy. nano reads argv[0] to decide
# whether it is in restricted mode, which a copy preserves.
for l in `find . -type l -print`; do
	d=`dirname $l`
	t=`ls -l $l | sed -e 's|^.*-> ||'`
	rm -f $l
	cp $d/$t $l || {
		echo "build-vols.sh: could not replace symlink $l -> $t" >&2; exit 1; }
done
[ `find . -type l -print | wc -l` -eq 0 ] || {
	echo "build-vols.sh: symlinks remain in the staged tree" >&2; exit 1; }
chmod 0755 bin/nano bin/rnano 2>/dev/null

# Public: the two commands and the manual pages.
#
# share/nano holds the 40-odd syntax files, share/doc the HTML manual and
# share/info the info manual. All three stay under the component root:
# share/info/dir is a shared index that would collide with the next package
# to ship one, and the syntax files are reached by absolute path from a
# nanorc, which the README gives for this root.
#
# OpenServer ships no nano, so nothing here is g-prefixed and nothing is
# shadowed.
find ./bin -type f -print | sort >  $STAGE.export
find ./share/man -type f -print | sort >> $STAGE.export

/bin/sh $MKVOL \
	-c $CODE \
	-V $VERSION \
	-v $VENDOR \
	-t $STAGE \
	-e $STAGE.export \
	-o $OUT \
	-D nano \
	-d "Scoexpert GNU nano editor"
