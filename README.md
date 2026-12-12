# Moose-PHP
A PHP importer for Moose: it builds a Famix model of a PHP project.

The meta-model is in [Famix-PHP](https://github.com/NicolasAnquetil/Famix-PHP), the language-independent importer in [ExternalParserImporter](https://github.com/NicolasAnquetil/ExternalParserImporter); both are loaded with this repository.

## Installation

In a [Moose](https://modularmoose.org) image, evaluate in a Playground:

```st
Metacello new
	baseline: 'MoosePHP';
	repository: 'github://NicolasAnquetil/Moose-PHP:main/src';
	load.
```

To load the tests too, replace `load` with `load: #( 'tests' )`.

In a plain Pharo image, the baseline also loads the parts of [Famix](https://github.com/moosetechnology/Famix) and [NeoJSON](https://github.com/svenvc/NeoJSON) it needs.

The importer parses PHP with [nikic/php-parser](https://github.com/nikic/PHP-Parser): it needs `php` on the path and the parser installed with Composer in a `php-parser/` folder next to the image (`composer require nikic/php-parser:^5.10` in that folder).
