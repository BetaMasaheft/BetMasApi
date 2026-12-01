// editors lookup — thin wrapper over BetMasWeb editors.xqm

it("GET /api/editors/PL returns the editor name", () => {
	cy.request({ url: "/api/editors/PL", failOnStatusCode: false }).then((res) => {
		expect(res.status).to.eq(200);
		expect(res.body).to.have.property("id", "PL");
		expect(res.body).to.have.property("name", "Pietro Maria Liuzzo");
	});
});

it("GET /api/editors/#PL strips the hash", () => {
	cy.request({
		url: "/api/editors/%23PL",
		failOnStatusCode: false,
	}).then((res) => {
		expect(res.status).to.eq(200);
		expect(res.body).to.have.property("id", "PL");
		expect(res.body).to.have.property("name", "Pietro Maria Liuzzo");
	});
});

it("GET /api/editors/NOPE returns 404", () => {
	cy.request({ url: "/api/editors/NOPE", failOnStatusCode: false }).then((res) => {
		expect(res.status).to.eq(404);
	});
});
