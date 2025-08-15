.PHONY: build init plan deploy outputs destroy

IMAGE ?= gcp-devops-framework:latest
SCENARIO ?= serverless_public
VARS ?= terraform.tfvars

build:
	docker build -t $(IMAGE) .

init:
	docker run --rm -it -v $$HOME/.config/gcloud:/root/.config/gcloud:ro -v $$PWD/terraform:/app/terraform:rw $(IMAGE) init --scenario $(SCENARIO) --var-file $(VARS)

plan:
	docker run --rm -it -v $$HOME/.config/gcloud:/root/.config/gcloud:ro -v $$PWD/terraform:/app/terraform:rw $(IMAGE) plan --scenario $(SCENARIO) --var-file $(VARS)

deploy:
	docker run --rm -it -v $$HOME/.config/gcloud:/root/.config/gcloud:ro -v $$PWD/terraform:/app/terraform:rw $(IMAGE) deploy --scenario $(SCENARIO) --var-file $(VARS)

outputs:
	docker run --rm -it -v $$HOME/.config/gcloud:/root/.config/gcloud:ro -v $$PWD/terraform:/app/terraform:rw $(IMAGE) outputs --scenario $(SCENARIO)

destroy:
	docker run --rm -it -v $$HOME/.config/gcloud:/root/.config/gcloud:ro -v $$PWD/terraform:/app/terraform:rw $(IMAGE) destroy --scenario $(SCENARIO)
