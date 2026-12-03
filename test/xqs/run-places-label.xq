xquery version "3.1";

(:~
 : Runs the places-label XQSuite on a live eXist (see places-label.xqm).
 : xst upload test/xqs/places-label.xqm /db/apps/BetMasApi/test/xqs/
 : xst exec -f test/xqs/run-places-label.xq
 :)
import module namespace test = "http://exist-db.org/xquery/xqsuite" at "resource:org/exist/xquery/lib/xqsuite/xqsuite.xql";

test:suite(inspect:module-functions(xs:anyURI("xmldb:exist:///db/apps/BetMasApi/test/xqs/places-label.xqm")))
