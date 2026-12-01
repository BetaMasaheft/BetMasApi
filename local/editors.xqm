xquery version "3.1" encoding "UTF-8";

(:~
 : Thin OpenAPI wrapper around BetMasWeb editors lookup.
 : Lookup-only: GET by editor id / initials.
 :)
module namespace apiEditors = "https://www.betamasaheft.uni-hamburg.de/BetMasApi/editors";

import module namespace editors = "https://www.betamasaheft.uni-hamburg.de/BetMasWeb/editors" at "xmldb:exist:///db/apps/BetMasWeb/modules/editors.xqm";
import module namespace roaster = "http://e-editiones.org/roaster";

(:~
 : Prefer Web editors:normalize-key when present; else local hash/space strip.
 : Soft-bind via function-lookup so this module still compiles against older
 : BetMasWeb (a missing Web symbol must not sink api.xql / all Roaster routes).
 :)
declare %private function apiEditors:normalize-key($key as xs:string) as xs:string {
	let $fn := function-lookup(
		QName("https://www.betamasaheft.uni-hamburg.de/BetMasWeb/editors", "normalize-key"),
		1
	)
	return if (exists($fn)) then
		$fn($key)
	else
		replace(normalize-space($key), "#", "")
};

(:~
 : GET /api/editors/{id} — resolve editor initials to a display name.
 : 200: { "id", "name" }; 404 when unknown.
 :)
declare function apiEditors:byId($request as map(*)) {
	let $raw as xs:string := string(($request?parameters?id, "")[1])
	let $id := apiEditors:normalize-key($raw)
	let $name := editors:editorKey($id)
	return if ($id and exists($name) and string($name) ne "") then
		map {"id": $id, "name": string($name)}
	else
		let $_ := util:log("INFO", "apiEditors:byId miss " || $raw)
		return roaster:response(404, ())
};
