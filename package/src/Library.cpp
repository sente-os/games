#include "Library.h"

#include <Directory.h>
#include <FindDirectory.h>
#include <Path.h>


BString
UserFolder(const char* subpath)
{
	BPath path;
	// ~/config/data is the home's packages', and read-only.
	find_directory(B_USER_NONPACKAGED_DATA_DIRECTORY, &path, true);
	path.Append("Games");
	path.Append(subpath);
	create_directory(path.Path(), 0755);
	return path.Path();
}
