#include "Attributes.h"

#include <Node.h>
#include <TypeConstants.h>

#include "Messages.h"


BString
GameTitle(const char* path)
{
	BString title;
	BNode(path).ReadAttrString("Game:Title", &title);
	return title;
}


void
AddPlay(const char* path, time_t start, int32 minutes)
{
	BNode node(path);
	if (node.InitCheck() != B_OK)
		return;
	node.WriteAttr("Game:Played", B_TIME_TYPE, 0, &start, sizeof(start));
	int32 played = 0;
	node.ReadAttr("Game:Minutes", B_INT32_TYPE, 0, &played, sizeof(played));
	played += minutes;
	node.WriteAttr("Game:Minutes", B_INT32_TYPE, 0, &played, sizeof(played));
}


BString
PlayerSignature(const char* path)
{
	uint32 hash = 2166136261u;  // FNV-1a
	for (const char* c = path; *c != '\0'; c++)
		hash = (hash ^ (uint8)*c) * 16777619u;
	BString signature;
	signature.SetToFormat("%s-%08" B_PRIx32, kPlayerSignature, hash);
	return signature;
}
