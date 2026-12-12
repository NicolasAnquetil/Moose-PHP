# Moose-PHP
A PHP parser for Moose

## Installation

In a [Moose](https://modularmoose.org) image, evaluate in a Playground:

```st
Metacello new
	baseline: 'MoosePHP';
	repository: 'github://NicolasAnquetil/Moose-PHP:main/src';
	load.
```

To load the tests too, replace `load` with `load: #( 'tests' )`.

In a plain Pharo image, the baseline also loads the parts of [Famix](https://github.com/moosetechnology/Famix) it needs.
