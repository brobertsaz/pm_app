module Api
  module V1
    class FilesController < BaseController
      before_action :set_attachable
      before_action :set_attachment, only: [:destroy, :download]

      def index
        attachments = @attachable.files.map do |file|
          {
            id: file.id,
            filename: file.filename.to_s,
            byte_size: file.byte_size,
            created_at: file.created_at
          }
        end
        render json: attachments
      end

      def create
        uploaded_files = []

        if params[:files].present?
          Array(params[:files]).each do |file|
            @attachable.files.attach(file)
            attachment = @attachable.files.attachments.last
            blob = attachment.blob
            uploaded_files << {
              id: attachment.id,
              filename: blob.filename.to_s,
              byte_size: blob.byte_size,
              created_at: blob.created_at
            }
          end
        end

        render json: uploaded_files, status: :created
      rescue => e
        render json: { error: e.message }, status: :unprocessable_entity
      end

      def destroy
        @attachment.purge
        head :no_content
      rescue => e
        render json: { error: e.message }, status: :unprocessable_entity
      end

      def download
        send_data @attachment.download,
                  filename: @attachment.filename.to_s,
                  type: @attachment.content_type,
                  disposition: 'attachment'
      rescue => e
        render json: { error: e.message }, status: :not_found
      end

      private

      def set_attachable
        if params[:task_id]
          @attachable = owned_tasks.find(params[:task_id])
        else
          @attachable = owned_projects.find(params[:project_id])
        end
      end

      def set_attachment
        @attachment = @attachable.files.find(params[:id])
      rescue ActiveRecord::RecordNotFound
        render json: { error: 'File not found' }, status: :not_found
      end
    end
  end
end
