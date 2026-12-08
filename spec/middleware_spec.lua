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

    describe("ratelimit", function()
        local function buckets()
            for i = 1, 10 do
                local name, value = debug.getupvalue(middleware.ratelimit_reset, i)
                if name == "buckets" then return value end
            end
        end

        local function count()
            local n = 0
            for _ in pairs(buckets()) do
                n = n + 1
            end
            return n
        end

        before_each(function()
            middleware.ratelimit_reset()
            middleware.ratelimit_configure(nil)
            middleware.ratelimit_set_global(nil)
        end)

        it("allows requests up to the limit and rejects the next one", function()
            middleware.ratelimit_configure({ ["*"] = { max = 2, window = 60 } })
            assert.is_true(middleware.ratelimit_check("10.0.0.1", "/a"))
            assert.is_true(middleware.ratelimit_check("10.0.0.1", "/a"))
            assert.is_false(middleware.ratelimit_check("10.0.0.1", "/a"))
            assert.is_true(middleware.ratelimit_check("10.0.0.2", "/a"))
        end)

        it("cleanup removes buckets idle for more than the stale window", function()
            middleware.ratelimit_check("10.0.0.1", "/a")
            for _, bucket in pairs(buckets()) do
                bucket.last_refill = os.time() - 400
            end
            middleware.ratelimit_cleanup()
            assert.are.equal(0, count())
        end)

        it("cleanup keeps buckets used recently", function()
            middleware.ratelimit_check("10.0.0.1", "/a")
            middleware.ratelimit_cleanup()
            assert.are.equal(1, count())
        end)
    end)
end)
