xquery version "3.1" encoding "UTF-8";

(:~
 : Thin OpenAPI wrapper around BetMasWeb editors lookup.
 : Lookup-only: GET by editor id / initials.
 :)
module namespace apiEditors = "https://www.betamasaheft.uni-hamburg.de/BetMasApi/editors";

import module namespace editors = "https://www.betamasaheft.uni-hamburg.de/BetMasWeb/editors" at "xmldb:exist:///db/apps/BetMasWeb/modules/editors.xqm";
import module namespace roaster = "http://e-editiones.org/roaster";

(:~
 : GET /api/editors/{id} — resolve editor initials to a display name.
 : 200: { "id", "name" }; 404 when unknown.
 : Hash stripping is delegated to editors:editorKey / editors:normalize-key.
 :)
declare function apiEditors:byId($request as map(*)) {
	let $raw as xs:string := string(($request?parameters?id, "")[1])
	let $id := editors:normalize-key($raw)
	let $name := editors:editorKey($id)
	return if ($id and exists($name)) then
		map {"id": $id, "name": $name}
	else
		let $_ := util:log("INFO", "apiEditors:byId miss " || $raw)
		return roaster:response(404, ())
};
