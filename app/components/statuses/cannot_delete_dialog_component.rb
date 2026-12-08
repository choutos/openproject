# frozen_string_literal: true

#-- copyright
# OpenProject is an open source project management software.
# Copyright (C) the OpenProject GmbH
#
# This program is free software; you can redistribute it and/or
# modify it under the terms of the GNU General Public License version 3.
#
# OpenProject is a fork of ChiliProject, which is a fork of Redmine. The copyright follows:
# Copyright (C) 2006-2013 Jean-Philippe Lang
# Copyright (C) 2010-2013 the ChiliProject Team
#
# This program is free software; you can redistribute it and/or
# modify it under the terms of the GNU General Public License
# as published by the Free Software Foundation; either version 2
# of the License, or (at your option) any later version.
#
# This program is distributed in the hope that it will be useful,
# but WITHOUT ANY WARRANTY; without even the implied warranty of
# MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
# GNU General Public License for more details.
#
# You should have received a copy of the GNU General Public License
# along with this program. If not, see <https://www.gnu.org/licenses/>.
#
# See COPYRIGHT and LICENSE files for more details.
#++

module Statuses
  class CannotDeleteDialogComponent < ApplicationComponent
    include OpTurbo::Streamable

    alias_method :status, :model

    options :blockers

    def dialog_id = "cannot-delete-status-dialog"

    def reasons
      return [t("statuses.cannot_delete_dialog.global_default")] if blockers.global_default?

      [work_packages_reason, archived_projects_reason, workflows_reason].compact
    end

    def show_work_packages? = !blockers.global_default? && blockers.work_package_count.positive?

    def show_workflows? = !blockers.global_default? && blockers.default_workflow_count.positive?

    private

    def work_packages_reason
      count = blockers.work_package_count
      t("statuses.cannot_delete_dialog.work_packages", count:) if count.positive?
    end

    def archived_projects_reason
      return if blockers.archived_projects.empty?

      t("statuses.cannot_delete_dialog.archived_projects_html",
        projects: helpers.archived_projects_urls_for(blockers.archived_projects))
    end

    def workflows_reason
      count = blockers.default_workflow_count
      t("statuses.cannot_delete_dialog.workflows", count:) if count.positive?
    end
  end
end
