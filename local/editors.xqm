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
 :)
declare function apiEditors:byId($request as map(*)) {
	let $id as xs:string := normalize-space($request?parameters?id)
	let $id := replace($id, "#", "")
	let $name := editors:editorKey($id)
	return if (exists($name) and $name ne "") then
		let $_ := util:log("INFO", "apiEditors:byId hit " || $id)
		return map {"id": $id, "name": $name}
	else
		let $_ := util:log("INFO", "apiEditors:byId miss " || $id)
		return roaster:response(404, ())
};
