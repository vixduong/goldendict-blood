# goldendict-blood

A desktop dictionary app: the user imports dictionaries they own and looks words up across them.

## Language

**Source Dictionary**:
A dictionary as the user supplies it, in a third-party format (StarDict or MDict), before the app has processed it.
_Avoid_: Raw dictionary, input file

**Import**:
The one-time conversion of a **Source Dictionary** into a **Dictionary** held in the **Library**.
_Avoid_: Indexing, loading, conversion

**Library**:
The app's own store of every imported **Dictionary**, in the app's own format.
_Avoid_: Database, index, cache

**Dictionary**:
One imported body of **Headwords** and their **Articles**, originating from a single **Source Dictionary**.

**Headword**:
The word or phrase a user looks up; each **Headword** in a **Dictionary** leads to one or more **Articles**.
_Avoid_: Entry, key, term

**Article**:
The content a **Dictionary** gives for a **Headword**: the definition, with its formatting and embedded resources.
_Avoid_: Definition, entry, page

**Folding**:
Reducing a **Headword** or a query to a comparison form that ignores case and diacritics, so that `tu dien` matches `từ điển`.
_Avoid_: Normalisation

**Suggestion**:
A **Headword** offered while the user types, because its **Folding** starts with or is close to the query's.
_Avoid_: Completion, match, hit

**Dictionary Group**:
A named, ordered selection of **Dictionaries** that a lookup is restricted to.

**History**:
The record of **Headwords** the user has looked up, most recent first.

**Reference App**:
GoldenDict-ng, whose observable lookup results define what is correct for this app.
_Avoid_: Upstream, original
