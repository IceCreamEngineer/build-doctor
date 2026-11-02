package tests

import (
	"build-doctor/entities"
	"build-doctor/tests/testDoubles"
	"build-doctor/useCases"
	"testing"
)

var presenter = testDoubles.PresenterSpy{}

func TestFailedBuild(t *testing.T) {
	builder := useCases.ArtifactBuilder{Builder: testDoubles.FailedBuilderStub{}, Presenter: presenter}
	buildResult := builder.Build(entities.Artifact{Name: "dummy", Version: "v1.2.3"})
	if buildResult.Error == nil {
		t.Errorf("Expected build error")
	}
	assertPresented(t, "Build of 'dummy:v1.2.3' failed with error:\nbuild failed")
}

func assertPresented(t *testing.T, presentedMessage string) {
	if presenter.GetPresented() != presentedMessage {
		t.Errorf("Expected presented message '%s' but got '%s'", presentedMessage, presenter.GetPresented())
	}
}
