class KanbanController < ApplicationController
  def index
    return unless params[:project_id]

    @project = Project.find(params[:project_id])
    authorize @project, :show?
  end
end
