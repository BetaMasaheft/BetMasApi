xquery version "3.1";

(:~
 : XQSuite for places:decidePlaceNameSource (KML placemark address).
 :
 : Not packaged (test/ is excluded from the xar). Upload to
 : /db/apps/BetMasApi/test/xqs/ and run with run-places-label.xq.
 :
 : The fixture ids are real expanded place records that are NOT listed in
 : lists/placeNamesLabels.xml and carry no title type=full, i.e. the shape the
 : whole corpus has once titles are no longer baked.
 :)
module namespace plt = "https://www.betamasaheft.uni-hamburg.de/BetMasApi/test/places-label";

declare namespace test = "http://exist-db.org/xquery/xqsuite";
declare namespace t = "http://www.tei-c.org/ns/1.0";

import module namespace places = "https://www.betamasaheft.uni-hamburg.de/BetMasApi/places" at "xmldb:exist:///db/apps/BetMasApi/local/places.xqm";
import module namespace config = "https://www.betamasaheft.uni-hamburg.de/BetMasWeb/config" at "xmldb:exist:///db/apps/BetMasWeb/modules/config.xqm";

declare variable $plt:list := doc("/db/apps/lists/placeNamesLabels.xml");

(: Fixture preconditions, so a data change cannot make the other tests vacuous. :)
declare %test:assertTrue function plt:fixture-unlisted-without-full-title() as xs:boolean {
	every
		$id in
		("LOC7444GolgolDaro", "INS1015BabahaAbbo") satisfies
		(
			empty($plt:list//t:item[@corresp = $id]) and
				exists(collection($config:data-root)/id($id)) and
				empty(collection($config:data-root)/id($id)//t:title[@type = "full"])
		)
};

declare %test:assertEquals("GolgolDaro") function plt:betmas-place-without-full-title() {
	places:decidePlaceNameSource($config:BMurl || "LOC7444GolgolDaro")
};

declare %test:assertEquals("Babaḥa ʾAbbo") function plt:betmas-institution-without-full-title() {
	places:decidePlaceNameSource($config:BMurl || "INS1015BabahaAbbo")
};

(: Listed external refs (wd and pleiades prefixes) keep the list label; the list is consulted first. :)
declare %test:assertTrue function plt:listed-external-ref-keeps-list-label() as xs:boolean {
	let $refs := (
		subsequence($plt:list//t:item[starts-with(@corresp, "wd:")]/@corresp/string(), 1, 3),
		subsequence($plt:list//t:item[starts-with(@corresp, "pleiades:")]/@corresp/string(), 1, 1)
	)
	return exists($refs) and
		(
			every
				$ref in
				$refs satisfies
				string(places:decidePlaceNameSource($ref)) = string(($plt:list//t:item[@corresp = $ref])[1])
		)
};

(: Unknown id: empty, never a catalog sentinel string or span element. :)
declare %test:assertEmpty function plt:unknown-betmas-id-is-empty() {
	places:decidePlaceNameSource($config:BMurl || "LOC0000000NoSuchPlace")
};

declare %test:assertEmpty function plt:non-betmas-ref-without-prefix-is-empty() {
	places:decidePlaceNameSource("LOC7444GolgolDaro")
};
