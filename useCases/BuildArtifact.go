package useCases

import (
	"build-doctor/entities"
	"build-doctor/ports"
)

type ArtifactBuilder struct {
	Builder   ports.Builder
	Presenter ports.Presenter
}

func (b *ArtifactBuilder) Build(artifact entities.Artifact) entities.BuildResult {
	buildResult := b.Builder.Build()
	if buildResult.Error != nil {
		b.Presenter.Present(
			"Build of '" + artifact.Name + ":" + artifact.Version + "' failed with error:\n" + buildResult.Error.Error())
	}
	return buildResult
}
