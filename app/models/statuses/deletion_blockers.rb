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
  class DeletionBlockers
    attr_reader :status

    def initialize(status)
      @status = status
    end

    def any? = global_default? || work_package_count.positive? || default_workflow_count.positive?

    def global_default? = status.is_default?

    def work_package_count
      @work_package_count ||= work_packages.count
    end

    # Work packages of archived projects are missing from the work package list.
    def archived_projects
      @archived_projects ||= Project.archived.where(id: work_packages.select(:project_id)).to_a
    end

    def default_workflow_count
      @default_workflow_count ||= status.defaulting_workflows.count
    end

    private

    def work_packages = WorkPackage.where(status:)
  end
end
