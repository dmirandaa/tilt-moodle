<?php

// Loaded by config.php before Moodle's lib/setup.php.
if (getenv('MOODLE_PHPUNIT') !== 'true') {
    return;
}

$runningphpunit = defined('PHPUNIT_TEST');
if ($CFG->dbtype !== 'mysqli') {
    if ($runningphpunit) {
        throw new RuntimeException('Automatic Moodle PHPUnit setup requires the MySQL backend in config.php.');
    }
    return;
}

$CFG->phpunit_dbname = 'moodle45_phpunit';
$CFG->phpunit_prefix = 'phpu45_';
$CFG->phpunit_dataroot = '/var/www/moodle_config/phpunit45data';

// Inherit the live site's connection settings and change only the database.
unset($CFG->phpunit_dbtype, $CFG->phpunit_dblibrary, $CFG->phpunit_dbhost,
    $CFG->phpunit_dbuser, $CFG->phpunit_dbpass, $CFG->phpunit_dboptions);

// Refuse to bootstrap PHPUnit if a persisted config points the live site at
// the test database or overlaps the dedicated test file directory.
if ($runningphpunit) {
    $livedata = realpath($CFG->dataroot);
    $testdata = realpath($CFG->phpunit_dataroot);
    if (strcasecmp($CFG->dbname, $CFG->phpunit_dbname) === 0
            || $CFG->prefix === $CFG->phpunit_prefix
            || $livedata === false
            || is_link($CFG->phpunit_dataroot)
            || ($testdata !== false && $testdata !== $CFG->phpunit_dataroot)
            || str_starts_with($livedata . '/', $CFG->phpunit_dataroot . '/')
            || str_starts_with($CFG->phpunit_dataroot . '/', $livedata . '/')) {
        throw new RuntimeException('Moodle PHPUnit requires a separate test database, prefix and data directory.');
    }
}
