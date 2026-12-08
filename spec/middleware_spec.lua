local middleware = require("mote.middleware")

describe("middleware", function()
    describe("cors", function()
        it("sends no cors headers by default", function()
            assert.are.same({}, middleware.cors_headers())
        end)

        describe("when configured without origin", function()
            before_each(function()
                middleware.configure_cors({})
            end)

            it("allows any origin by default", function()
                assert.are.equal("*", middleware.cors_headers()["Access-Control-Allow-Origin"])
            end)
        end)

        describe("when configured", function()
            before_each(function()
                middleware.configure_cors({
                    origin = "https://example.com",
                    methods = "GET, POST",
                    headers = "Content-Type",
                })
            end)

            it("sends configured headers", function()
                local headers = middleware.cors_headers()
                assert.are.equal("https://example.com", headers["Access-Control-Allow-Origin"])
                assert.are.equal("GET, POST", headers["Access-Control-Allow-Methods"])
                assert.are.equal("Content-Type", headers["Access-Control-Allow-Headers"])
            end)

            it("scopes allow-methods to the request", function()
                local headers = middleware.cors_headers("GET, OPTIONS")
                assert.are.equal("GET, OPTIONS", headers["Access-Control-Allow-Methods"])
                assert.are.equal("GET, POST", middleware.cors_headers()["Access-Control-Allow-Methods"])
            end)

            it("returns a fresh table per call", function()
                local headers = middleware.cors_headers()
                headers["X-Extra"] = "1"
                assert.is_nil(middleware.cors_headers()["X-Extra"])
            end)
        end)
    end)
end)
