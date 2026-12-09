package connection

import (
	"net/http"
	"reflect"
)

// otelHTTPPkgPath is the import path of the otelhttp instrumentation package.
const otelHTTPPkgPath = "go.opentelemetry.io/contrib/instrumentation/net/http/otelhttp"

// isOTelHTTPTransport reports whether rt was built by otelhttp.NewTransport.
//
// Since otelhttp v0.73.0 NewTransport returns an unexported type behind
// http.RoundTripper, so the exported *otelhttp.Transport assertion no longer
// exists; match the concrete type's package to avoid instrumenting twice.
func isOTelHTTPTransport(rt http.RoundTripper) bool {
	if rt == nil {
		return false
	}
	t := reflect.TypeOf(rt)
	if t.Kind() == reflect.Pointer {
		t = t.Elem()
	}
	return t.PkgPath() == otelHTTPPkgPath
}
