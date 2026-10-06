import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../constants.dart';
import '../screens/post_card.dart'; // for FirestorePostCard
import 'package:flutter/foundation.dart';
import '../screens/view_profile_page.dart';
import '../screens/view_profile_page_mobile.dart';
import '../screens/oc_lore_page.dart'; // for HashtagPage

// ─────────────────────────────────────────────
//  SEARCH PAGE
// ─────────────────────────────────────────────
class SearchPage extends StatefulWidget {
  final String? initialTag;
  const SearchPage({super.key, this.initialTag});
  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  final _ctrl = TextEditingController();
  String _query = "";
  String _tab = "Posts";

  @override
  void initState() {
    super.initState();
    if (widget.initialTag != null) {
      _ctrl.text = widget.initialTag!;
      _query = widget.initialTag!.trim();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kNight,
      appBar: AppBar(
        backgroundColor: kDeep,
        elevation: 0,
        leading: IconButton(
          icon:
              const Icon(Icons.arrow_back_ios, size: 16, color: Colors.white70),
          onPressed: () => Navigator.pop(context),
        ),
        title: TextField(
          controller: _ctrl,
          autofocus: true,
          style: const TextStyle(color: Colors.white),
          decoration: InputDecoration(
            hintText: "Search posts, #tags, @handle...",
            hintStyle: TextStyle(color: Colors.white.withValues(alpha: 0.3)),
            border: InputBorder.none,
          ),
          onChanged: (v) => setState(() => _query = v.trim()),
        ),
      ),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            children: ["Posts", "Hashtags", "People @handles"]
                .map((t) => GestureDetector(
                      onTap: () => setState(() => _tab = t),
                      child: Container(
                        margin: const EdgeInsets.only(right: 10),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 7),
                        decoration: BoxDecoration(
                          color: _tab == t
                              ? kGold.withValues(alpha: 0.12)
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                              color: _tab == t ? kGold : Colors.white12),
                        ),
                        child: Text(t,
                            style: TextStyle(
                                color: _tab == t ? kGoldLight : Colors.white38,
                                fontSize: 13)),
                      ),
                    ))
                .toList(),
          ),
        ),
        Container(height: 0.5, color: Colors.white12),
        Expanded(
          child: _query.isEmpty
              ? const Center(
                  child: Text("Start typing to search the realm...",
                      style: TextStyle(color: Colors.white24)))
              : _tab == "Hashtags"
                  ? _HashtagResults(query: _query)
                  : _tab == "People @handles"
                      ? _PeopleResults(query: _query)
                      : _PostResults(query: _query),
        ),
      ]),
    );
  }
}

class _PostResults extends StatelessWidget {
  final String query;
  const _PostResults({required this.query});
  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection("posts")
          .where("hashtags", arrayContains: query.replaceAll("#", ""))
          .limit(20)
          .snapshots(),
      builder: (_, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator(color: kGold));
        }
        final docs = snap.data?.docs ?? [];
        if (docs.isEmpty) {
          return const Center(
              child: Text("No posts found.",
                  style: TextStyle(color: Colors.white38)));
        }
        return ListView.separated(
          itemCount: docs.length,
          separatorBuilder: (_, __) => Container(
              height: 0.5, color: Colors.white.withValues(alpha: 0.06)),
          itemBuilder: (_, i) => FirestorePostCard(doc: docs[i]),
        );
      },
    );
  }
}

class _HashtagResults extends StatelessWidget {
  final String query;
  const _HashtagResults({required this.query});
  @override
  Widget build(BuildContext context) {
    final tag = query.replaceAll("#", "");
    return ListTile(
      leading: const Icon(Icons.tag, color: kRebelLight),
      title: Text("#$tag",
          style:
              const TextStyle(color: kRebelLight, fontWeight: FontWeight.w700)),
      subtitle: const Text("Tap to explore",
          style: TextStyle(color: Colors.white38, fontSize: 12)),
      onTap: () => Navigator.push(
          context, MaterialPageRoute(builder: (_) => HashtagPage(tag: tag))),
    );
  }
}

class _PeopleResults extends StatelessWidget {
  final String query;
  const _PeopleResults({required this.query});
  @override
  Widget build(BuildContext context) {
    // strip @ if user typed it
    final cleanQuery = query.replaceAll("@", "").toLowerCase();
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection("users")
          .where("handle", isGreaterThanOrEqualTo: cleanQuery)
          .where("handle", isLessThanOrEqualTo: "$cleanQuery\uf8ff")
          .limit(20)
          .snapshots(),
      builder: (_, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator(color: kGold));
        }
        final docs = snap.data?.docs ?? [];
        if (docs.isEmpty) {
          return Center(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Text("🔍", style: TextStyle(fontSize: 32)),
            const SizedBox(height: 12),
            Text("No one found with @$cleanQuery",
                style: const TextStyle(color: Colors.white38)),
            const SizedBox(height: 4),
            const Text("Try their exact unique ID",
                style: TextStyle(color: Colors.white24, fontSize: 12)),
          ]));
        }
        return ListView.builder(
          itemCount: docs.length,
          itemBuilder: (_, i) {
            final d = docs[i].data();
            final handle = d["handle"] as String? ?? "";
            final username = d["username"] as String? ?? "rebel";
            return ListTile(
              leading: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(colors: [
                    kRebel.withValues(alpha: 0.5),
                    kGold.withValues(alpha: 0.5)
                  ]),
                ),
                child: d["photoUrl"] != null
                    ? ClipOval(
                        child: Image.network(d["photoUrl"], fit: BoxFit.cover))
                    : const Center(
                        child: Text("🌙", style: TextStyle(fontSize: 16))),
              ),
              title: Text(username,
                  style: const TextStyle(
                      color: Colors.white, fontWeight: FontWeight.w700)),
              subtitle: Text(
                handle.isNotEmpty ? "@$handle" : (d["bio"] ?? ""),
                style: const TextStyle(color: Colors.white38, fontSize: 12),
              ),
              onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => kIsWeb
                          ? ViewProfilePage(userId: docs[i].id)
                          : ViewProfilePageMobile(userId: docs[i].id))),
            );
          },
        );
      },
    );
  }
}
