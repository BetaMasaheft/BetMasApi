xquery version "3.1" encoding "UTF-8";

(:~
 : kwic and simple search from API
 :
 : @author Pietro Liuzzo
 :)
module namespace apiS = "https://www.betamasaheft.uni-hamburg.de/BetMasApi/apiSearch";

declare namespace test = "http://exist-db.org/xquery/xqsuite";
declare namespace t = "http://www.tei-c.org/ns/1.0";
(: For REST annotations :)
declare namespace output = "http://www.w3.org/2010/xslt-xquery-serialization";
declare namespace json = "http://www.json.org";

import module namespace config = "https://www.betamasaheft.uni-hamburg.de/BetMasWeb/config" at "xmldb:exist:///db/apps/BetMasWeb/modules/config.xqm";
import module namespace kwic = "http://exist-db.org/xquery/kwic" at "resource:org/exist/xquery/lib/kwic.xql";
import module namespace all = "https://www.betamasaheft.uni-hamburg.de/BetMasWeb/all" at "xmldb:exist:///db/apps/BetMasWeb/modules/all.xqm";
import module namespace log = "http://www.betamasaheft.eu/log" at "xmldb:exist:///db/apps/BetMasWeb/modules/log.xqm";
import module namespace exptit = "https://www.betamasaheft.uni-hamburg.de/BetMasWeb/exptit" at "xmldb:exist:///db/apps/BetMasWeb/modules/exptit.xqm";

(:~
 : Upper bound on the number of hits serialised by one response.
 :
 : A full-text query can match tens of thousands of documents, and each hit
 : costs a keyword expansion plus a title lookup. Both search functions
 : therefore truncate *before* building the per-hit payload rather than
 : afterwards, so a broad query stays a cheap request. The true match count is
 : still reported as "total", together with "returned" and "truncated", so a
 : caller can always tell a truncated page from a complete result set.
 :)
declare variable $apiS:MAX-HITS := 100;

declare variable $apiS:collection-root := collection($config:data-root);

declare variable $apiS:collection-rootMS := collection($config:data-rootMS);

declare variable $apiS:collection-rootW := collection($config:data-rootW);

declare variable $apiS:collection-rootPlIn := collection($config:data-rootPl, $config:data-rootIn);

declare variable $apiS:collection-rootIn := collection($config:data-rootIn);

declare variable $apiS:collection-rootN := collection($config:data-rootN);

declare variable $apiS:collection-rootS := collection($config:data-rootS);

declare variable $apiS:collection-rootA := collection($config:data-rootA);

declare variable $apiS:collection-rootPr := collection($config:data-rootPr);

(:~
 : Serializes HTML nodes to a string for embedding in a JSON value. The JSON
 : serializer would otherwise write nodes as XML, turning an empty
 : <span class="previous"></span> into a self-closing <span class="previous"/>,
 : which HTML parsers treat as an open tag.
 :)
declare %private function apiS:html-string($nodes as node()*) as xs:string {
	replace(
		serialize($nodes, map {"method": "html", "html-version": 5.0, "indent": false()}),
		"^<!DOCTYPE html>\s*",
		"",
		"i"
	)
};

declare function apiS:titleTest($request as map(*)) {
	let $id := $request?parameters?id
	return map {"title": exptit:printTitleID($id)}
};

(:~
 : returns a map containing the KWIC hits from the evaluation of an xpath containing lucene full text index queries for the API search.
 :)
declare function apiS:kwicSearch($request as map(*)) {
	let $q as xs:string* := $request?parameters?q
	return if ($q = "" or $q = " ") then (
		<json:value>
			<json:value json:array="true">
				<info>you have to specify a query string and a list or elements, sorry</info>
			</json:value>
		</json:value>
	) else if (all:lucene-wildcard-too-broad(string-join($q, " "))) then (
		<json:value>
			<json:value json:array="true"><info>{ $all:LUCENE-WILDCARD-TOO-BROAD-MSG }</info></json:value>
		</json:value>
	) else
		let $log := log:add-log-message("/api/kwicsearch?q=" || $q, sm:id()//sm:real/sm:username/string(), "REST")
		let $login := xmldb:login($config:data-root, $config:ADMIN, $config:ppw)

		let $hits := $apiS:collection-root/t:TEI[ft:query(., $q)]
		let $c := count($hits)
		let $shown := subsequence($hits, 1, $apiS:MAX-HITS)
		let $hi :=
			for $hit in $shown
			let $expanded := kwic:expand($hit)
			let $root := root($hit)/t:TEI
			group by $R := $root
			let $id := string($R/@xml:id)
			let $title := exptit:printTitleID($id)
			let $collection := switch ($R/@type)
				case "mss" return
					"manuscripts"
				case "place" return
					"places"
				case "work" return
					"works"
				case "nar" return
					"narratives"
				case "studies" return
					"studies"
				case "ins" return
					"institutions"
				case "pers" return
					"persons"
				default return
					"authority-files"
			let $count := count($expanded//exist:match)
			let $results :=
				for $ex in $expanded
				for $match in subsequence($ex//exist:match, 1, 3)
				return apiS:html-string(kwic:get-summary($ex, $match, <config width="40" />))
			let $pname := $expanded//exist:match[ancestor::t:div[@type eq "edition"]]
			let $text := if ($pname) then
				"text"
			else
				"main"
			let $textpart := if ($text = "text") then
				let $tpart := $expanded//exist:match[ancestor::t:div[@type eq "edition"]][1]/ancestor::t:div[@type eq
					"textpart"][1]/@n
				return if ($tpart[1]) then
					string($tpart[1])
				else if ($tpart = "") then
					"1"
				else
					"1"
			else (
				"1"
			)

			return map {
				"id": $id,
				"text": $text,
				"textpart": $textpart,
				"collection": $collection,
				"title": $title,
				"hitsCount": $count,
				"results": $results
			}
		return if ($c gt 0) then (
			map {"items": array { $hi }, "total": $c, "returned": count($hi), "truncated": $c gt count($hi)}
		) else
			<json:value><json:value json:array="true"><info>No results, sorry</info></json:value></json:value>
};

(:~
 : returns a json object containing the hits from the evaluation of an xpath containing lucene full text index queries for the API search.
 :)
declare function apiS:search($request as map(*)) {
	let $element as xs:string+ := $request?parameters?element
	let $q as xs:string* := $request?parameters?q
	let $collection as xs:string* := $request?parameters?collection
	let $script as xs:string* := $request?parameters?script
	let $material as xs:string* := $request?parameters?material
	let $term as xs:string* := $request?parameters?term
	let $homophones as xs:string* := $request?parameters?homophones
	let $descendants as xs:string* := $request?parameters?descendants
	return if ($q = "" or $q = " " or $element = "") then (
		<json:value>
			<json:value json:array="true">
				<info>you have to specify a query string and a list or elements, sorry</info>
			</json:value>
		</json:value>
	) else if (all:lucene-wildcard-too-broad(string-join($q, " "))) then (
		<json:value>
			<json:value json:array="true"><info>{ $all:LUCENE-WILDCARD-TOO-BROAD-MSG }</info></json:value>
		</json:value>
	) else
		let $log := log:add-log-message("/api/search?q=" || $q, sm:id()//sm:real/sm:username/string(), "REST")
		let $login := xmldb:login($config:data-root, $config:ADMIN, $config:ppw)
		let $SearchOptions := <options>
			<default-operator>or</default-operator>
			<phrase-slop>0</phrase-slop>
			<leading-wildcard>no</leading-wildcard>
			<filter-rewrite>yes</filter-rewrite>
		</options>
		let $script := if ($script != "") then (
			"[descendant::t:handNote/@script eq '" || $script || "' ]"
		) else
			""
		let $material := if ($material != "") then (
			"[descendant::t:TEI//t:material/@key eq '" || $material || "' ]"
		) else
			""
		let $term := if ($term != "") then (
			"[descendant::t:TEI//t:term/@key eq '" || $term || "' ]"
		) else
			""

		let $targetCol := switch ($collection)
			case "manuscripts" return
				$apiS:collection-rootMS
			case "works" return
				$apiS:collection-rootW
			case "places" return
				$apiS:collection-rootPlIn
			case "institutions" return
				$apiS:collection-rootIn
			case "narratives" return
				$apiS:collection-rootN
			case "studies" return
				$apiS:collection-rootS
			case "authority-files" return
				$apiS:collection-rootA
			case "persons" return
				$apiS:collection-rootPr
			default return
				$apiS:collection-root

		let $query-string := if ($homophones = "true") then
			if (contains($q, "AND")) then
				(
					let $parts :=
						for $qpart in tokenize($q, "AND")
						return all:substitutionsInQuery($qpart)
					return "(" || string-join($parts, ") AND (")
				) ||
					")"
			else if (contains($q, "OR")) then
				(
					let $parts :=
						for $qpart in tokenize($q, "OR")
						return all:substitutionsInQuery($qpart)
					return "(" || string-join($parts, ") OR (")
				) ||
					")"
			else
				all:substitutionsInQuery($q)
		else (
			$q
		)

		let $queryhits := "$targetCol/t:TEI[ft:query(.,$query-string, $SearchOptions)]" || $material || $script || $term
		let $hits := util:eval($queryhits)
		let $c := count($hits)
		let $shown := subsequence($hits, 1, $apiS:MAX-HITS)

		let $results :=
			for $hit in $shown
			let $expanded := kwic:expand($hit)
			let $id := string($hit/ancestor-or-self::t:TEI/@xml:id)
			let $t := normalize-space(exptit:printTitleID($id))
			let $r :=
				for $x in $expanded//exist:match/parent::t:*
				return normalize-space(string-join($x//text(), " "))
			return map {"id": $id, "title": $t, "result": $r}

		return if ($c gt 0) then (
			map {"items": array { $results }, "total": $c, "returned": count($results), "truncated": $c gt count($results)}
		) else
			<json:value><json:value json:array="true"><info>No results, sorry</info></json:value></json:value>
};
