# FamixPHP importer — analysis

Status: analysis only, nothing implemented yet. To be revisited when the importer is built.

Two questions: which parser to build the importer on, and how to resolve symbols.

# Part 1 — Parser options

SmaCC can be used, but it has no PHP grammar: its repository (`j-brant/SmaCC`) holds about 25
parsers (Java, C#, Python, JavaScript, Ruby, Kotlin, Rust, Swift, Go…), not PHP.

## Option A — tree-sitter (recommended)

- **How**: the community grammar `tree-sitter/tree-sitter-php` (actively maintained), compiled
  to a `.so` and read through `Evref-BL/Pharo-Tree-Sitter`. `moosetechnology/TreeSitterFamixIntegration`
  gives the importer base: visitor, source anchors, symbol-resolution helpers. Already used in
  the `curl-251106` image.
- **For**: a parser for the whole language right away (PHP mixed with HTML, heredocs,
  attributes…), tolerant of syntax errors. The work is only the visitor from tree nodes to Famix
  entities: the fastest path.
- **Against**: a native library to compile and ship for each platform. The tree is a generic
  concrete syntax tree: the visitor works on node type names, not typed Pharo classes. No name
  resolution (see part 2).

## Option B — SmaCC

- **How**: write a PHP grammar for SmaCC. A shortcut: convert the ANTLR `grammars-v4` PHP grammar
  with `SmaCC_Antlr_Parser`, but only as a starting point, because its lexer relies on modes and
  Java predicates (inline HTML, heredoc/nowdoc, string interpolation) that must be rewritten as
  SmaCC scanner states.
- **For**: pure Pharo, no native dependency. Typed AST classes and visitors, the SmaCC rewrite
  engine. The best base for a FAST-PHP model (fine-grained AST) or code transformations.
- **Against**: the most work: weeks of grammar writing and debugging before a first import.
  Keeping it in step with new PHP versions is our job. Name resolution still to do.

## Option C — an external PHP tool (nikic/PHP-Parser), the "Verveine" approach

- **How**: a PHP program parses with nikic/PHP-Parser (the reference parser, used by PHPStan
  and Rector) and writes either the AST as JSON, for a Pharo importer to read, or directly a
  Famix model (JSON/MSE), as VerveineJ does for Java.
- **For**: the most faithful parse. Its `NameResolver` gives fully qualified names, but that is
  only layer 1 of part 2, the easy one.
- **Against**: needs PHP and Composer. A second language outside the image, and a separate step
  for users.

### Installation and first trial (2026-12-10)

- PHP and Composer: `sudo apt install -y php-cli composer` (Ubuntu 26.04: PHP 8.5.4, Composer 2.9.5).
- Parser: `composer require nikic/php-parser` (v5.10.0), installed outside this repository, in
  `php-parser/` next to the Pharo image.
- Trial: `vendor/bin/php-parse -N -j file.php` parses a file with names resolved (`-N`, the
  `NameResolver`) and dumps its AST as JSON (`-j`). On a sample,
  `class User extends Base implements HasName` gives `App\Model\User`, `App\Model\Base` and
  `App\Contracts\HasName`: fully qualified names, `use` imports applied.
- Limit: `php-parse` is a debugging tool. It prints banner lines (`====> File …`,
  `==> JSON dump:`) before the JSON and takes files one by one. An importer needs a short PHP
  script of our own: walk a project folder, parse each file with `NameResolver`, and write clean
  JSON (or the Famix model directly).

## Comparison

| | Effort to a first import | Dependencies | Name resolution | Later FAST / rewriting |
|---|---|---|---|---|
| tree-sitter | Low | Native `.so` | Ours | Possible, generic tree |
| SmaCC | High | None (pure Pharo) | Ours | Best |
| nikic/PHP-Parser | Medium | PHP + Composer | Names only | Hard (outside Pharo) |

Recommendation: tree-sitter for the importer; SmaCC only if FAST-PHP or rewriting tools become
a goal, possibly later.

# Part 2 — Symbol resolution

Whatever the parser, the importer needs a symbol resolver: none of them links a name to its
declaration, except nikic's `NameResolver`, which only does layer 1 below.

Overall: a resolver good enough for a Famix importer is medium-sized work. It only gets hard for
the precise target of calls on untyped objects.

## 1. Names — easy (a few days)

Two passes: first collect every declaration of every file, then resolve.

- `\A\B` (fully qualified): as is.
- `A\B` (qualified): if `A` is a `use` alias, replace it; otherwise prefix the current namespace.
- `B` (unqualified class name): the matching `use` import, otherwise the current namespace.
- Unqualified **function or constant** name: PHP tries the current namespace, then falls back to
  the global one. Statically: `Ns\strlen` if it exists, otherwise `\strlen`.
- `use function` and `use const` import functions and constants.
- Class, function and namespace names are case-insensitive; constants and variables are case-sensitive.

## 2. Static references — moderate (a few days)

`extends`, `implements`, trait `use`, type hints, `new X`, `X::m()`, `X::CONST`, `instanceof`,
`catch`: all resolved by layer 1.

Less trivial: the lookup behind `self::`, `parent::` and `static::` — the class, then its traits,
then the superclass chain. Trait conflict resolution (`insteadof`, `as`) can come later.

## 3. Variables — easy

- A variable's scope is the whole function (no block scope).
- `global $x`, `static $x`.
- Closures capture with `use ($x)`; arrow functions (`fn`) capture the outer scope by value automatically.
- `$this` is an implicit variable.

## 4. Calls on objects (`$obj->m()`) — the hard part

PHP is dynamically typed; levels of precision:

- **By name** (cheap): every method named `m` is a candidate of the invocation, as Famix does for
  Smalltalk and Python.
- **Local type inference** (one or two more weeks): declared types of parameters, properties and
  return values, `$x = new Foo`, PHPDoc (`@var`, `@param`, `@return`), `$this`. Modern PHP
  (7.4+) is typed enough for this to work well.
- **Out of reach statically**: magic methods (`__call`, `__get`), `$obj->$name()`, `new $class`,
  string callables, `call_user_func`, variable variables. They become candidates by name, or
  unknown entities.

## Other points

- **External code**: `vendor/` (Composer packages) and PHP's thousands of built-in functions and
  classes become stub entities, created on demand or taken from JetBrains' `phpstorm-stubs`.
- **Legacy PHP without namespaces**: what is visible depends on the `include`/`require` graph, and
  some functions are declared conditionally. First version: everything is global.

## Estimate

| Scope | Effort |
|---|---|
| Layers 1–3, plus candidates by name for `$obj->m()` | about 1–2 weeks |
| Plus type inference from declarations and PHPDoc | about 2 more weeks |
| PHPStan-level precision | not a reasonable goal |

## Existing infrastructure to check

TreeSitterFamixIntegration (moosetechnology) seems to include a generic symbol-resolution
framework (scopes, resolvable references) used by the Famix-Python importer. Not checked yet: if
it is there, it covers the plumbing and only the PHP rules above remain to write.
