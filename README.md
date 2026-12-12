# Moose-PHP
A PHP importer for Moose: it builds a Famix model of a PHP project.

The meta-model is in [Famix-PHP](https://github.com/NicolasAnquetil/Famix-PHP), the language-independent importer in [ExternalParserImporter](https://github.com/moosetechnology/ExternalParserImporter); both are loaded with this repository.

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

### PHP parser

The importer parses PHP with [nikic/php-parser](https://github.com/nikic/PHP-Parser), at the version fixed by `php/composer.json` and `php/composer.lock`. It needs `php` and [Composer](https://getcomposer.org) on the path. After loading, install the parser in the `php/` folder of the repository's checkout (under `pharo-local/iceberg/NicolasAnquetil/Moose-PHP/`):

```sh
cd php
composer install
```

Use `composer install`, never `composer update`: the lock file fixes the parser's exact revision. To use a parser installed elsewhere, send `#phpParserFolder:` to the importer.

Upgrading the parser is a commit of its own: change the version in `php/composer.json`, run `composer update nikic/php-parser`, run the tests, commit `composer.json` and `composer.lock`.
