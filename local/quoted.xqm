xquery version "3.1" encoding "UTF-8";

(:~
 : Shared helper for values placed inside single-quoted string literals.
 :)
module namespace quoted = "https://www.betamasaheft.uni-hamburg.de/BetMasApi/quoted";

(:~
 : Doubles single quotes so $value can sit inside a single-quoted string literal.
 :
 : @param $value text placed between single quotes
 : @return $value with each apostrophe doubled, or the empty sequence when $value is empty
 :)
declare function quoted:single($value as xs:string?) as xs:string? {
	if (empty($value)) then (
	) else
		replace($value, "'", "''")
};
